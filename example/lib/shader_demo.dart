import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:example/utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:romantic_shader_widget/romantic_shader_widget.dart';

const Map<String, String> _availableShaders = {
  '2D Cloud': 'assets/generated_shaders/2d_cloud.frag',
  'Fractal Thing': 'assets/generated_shaders/fractal_thing.frag',
  'Liquid Glass': 'assets/generated_shaders/liquid_glass.frag',
};

const List<String> _sampleTextures = ['assets/textures/sample_bg.jpg'];

const Map<String, Color> _fallbackColorOptions = {
  'Transparent': Colors.transparent,
  'Black': Colors.black,
  'White': Colors.white,
  'Deep Purple': Colors.deepPurple,
  'Blue Grey': Colors.blueGrey,
  'Teal': Colors.teal,
};

final math.Random _random = math.Random();

class ShaderDemo extends StatefulWidget {
  const ShaderDemo({super.key});

  @override
  State<ShaderDemo> createState() => _ShaderDemoState();
}

class _ShaderDemoState extends State<ShaderDemo> {
  static const double _compactLayoutBreakpoint = 980;

  bool _loading = true;
  bool _controlsEnabled = true;
  String _selectedShaderAssetPath = _availableShaders.entries.first.value;
  bool _showOverlayChild = false;
  bool _enableGestureControls = true;
  bool _enableAdaptivePerformance = false;
  bool _limitTargetFrameRate = false;
  double _mouseSensitivity = 0.01;
  double _timeScale = 1.0;
  double _maxZoom = 10.0;
  bool _paused = false;
  bool _invertPan = false;
  bool _resetOnDoubleTap = true;
  final RomanticShaderController _shaderController = RomanticShaderController();
  double _renderScale = 1.0;
  double _adaptiveMinRenderScale = 0.5;
  double _adaptiveFrameBudgetMs = 16.0;
  double _adaptiveAdjustmentIntervalMs = 500.0;
  double _animationDurationSeconds = 10.0;
  double _gestureThrottleMs = 16.0;
  int _targetFrameRate = 30;
  String _selectedFallbackColorName = 'Black';

  double _gestureMouseX = 0.0;
  double _gestureMouseY = 0.0;
  double _gestureCameraOffsetX = 0.0;
  double _gestureCameraOffsetY = 0.0;
  double _gestureViewportScale = 1.0;

  Map<String, UniformValue> _uniformFloatValues = {};
  final Map<String, ui.Image> _uniformTextureValues = {};
  ShaderUniformBindings _uniformBindings = const ShaderUniformBindings();

  @override
  void initState() {
    unawaited(_updateSelectedShader());
    super.initState();
  }

  @override
  void dispose() {
    _shaderController.dispose();
    super.dispose();
  }

  Future<void> _updateSelectedShader() async {
    debugPrint(
      '_updateSelectedShader: Starting update for $_selectedShaderAssetPath',
    );
    setState(() {
      _loading = true;
    });
    _uniformTextureValues.clear();
    await _loadShaderProperties();
    await _loadShaderUniforms();
    debugPrint(
      '_updateSelectedShader: Finished loading, setting loading to false',
    );
    if (_uniformBindings.sampler2DBindings.isNotEmpty &&
        _uniformTextureValues.isEmpty) {
      if (_selectedShaderAssetPath.contains('liquid_glass')) {
        final texture = _sampleTextures.firstWhere(
          (e) => e.contains('sample_bg'),
        );
        final image = await loadImageAsset(texture);
        if (image.isSuccess) {
          setState(() {
            _uniformTextureValues['iChannel0'] = image.image!;
          });
        }
      } else {
        await _generateRandomTextures();
      }
    }
    await _ensureSamplerTexturesBound();
    setState(() {
      _loading = false;
    });
  }

  Future<void> _loadShaderUniforms() async {
    debugPrint(
      '_loadShaderUniforms: Loading uniforms from $_selectedShaderAssetPath',
    );
    try {
      final uniforms = await readShaderUniformsFromAsset(
        _selectedShaderAssetPath,
      );
      debugPrint(
        '_loadShaderUniforms: Loaded uniforms: ${uniforms.toNamesByType()}',
      );
      setState(() {
        _uniformBindings = uniforms;
      });
    } catch (error) {
      debugPrint('_loadShaderUniforms: Failed to load uniforms: $error');
      setState(() {
        _uniformBindings = const ShaderUniformBindings();
      });
    }
  }

  Future<void> _loadShaderProperties() async {
    final shaderName = _getShaderName(_selectedShaderAssetPath);
    final propertiesBaseDir = 'assets/generated_properties';
    debugPrint('_loadShaderProperties: Loading properties for $shaderName');
    final rawProperties = await loadJsonAsset(
      '$propertiesBaseDir/$shaderName.json',
    );

    // Supports both legacy flat schema and converter nested schema.
    final dynamic candidateFloats = rawProperties['floats'];
    final Map<String, dynamic> properties =
        candidateFloats is Map<String, dynamic>
        ? candidateFloats
        : rawProperties;

    final parsedFloatProperties = <String, UniformValue>{};
    for (final entry in properties.entries) {
      final value = entry.value;
      if (value is! Map<String, dynamic>) {
        continue;
      }
      if (!(value.containsKey('defaultValue') &&
          value.containsKey('min') &&
          value.containsKey('max'))) {
        continue;
      }
      parsedFloatProperties[entry.key] = UniformValue.fromMap(value);
    }

    debugPrint('_loadShaderProperties: Loaded properties: $rawProperties');
    setState(() {
      _uniformFloatValues = parsedFloatProperties;
    });
  }

  void _generateRandomProperties() async {
    setState(() {
      _uniformFloatValues = _uniformFloatValues.map(
        (k, v) => MapEntry(
          k,
          v.copyWith(value: _random.nextDouble() * (v.max - v.min) + v.min),
        ),
      );
    });
  }

  void _resetToDefaultProperties() async {
    setState(() {
      _uniformFloatValues = _uniformFloatValues.map(
        (k, v) => MapEntry(k, v.copyWith(value: v.defaultValue)),
      );
    });
  }

  /// Extract shader name from shader path
  String _getShaderName(String shaderPath) {
    final fileName = shaderPath
        .substring(shaderPath.lastIndexOf('/') + 1)
        .replaceAll('.frag', '');
    return fileName;
  }

  /// Build shader uniforms from loaded properties and background image
  ShaderUniforms _buildShaderUniforms() {
    final builder = ShaderUniformsBuilder();
    builder.addFloats(_uniformFloatValues);
    builder.addTextures(_uniformTextureValues);
    return builder.build();
  }

  Color get _selectedFallbackColor =>
      _fallbackColorOptions[_selectedFallbackColorName] ?? Colors.black;

  Duration get _animationDuration =>
      Duration(milliseconds: (_animationDurationSeconds * 1000).round());

  Duration get _gestureThrottleDuration =>
      Duration(milliseconds: _gestureThrottleMs.round());

  Duration get _adaptiveFrameBudget =>
      Duration(milliseconds: _adaptiveFrameBudgetMs.round());

  Duration get _adaptiveAdjustmentInterval =>
      Duration(milliseconds: _adaptiveAdjustmentIntervalMs.round());

  Future<void> _generateRandomTextures() async {
    if (_uniformBindings.sampler2DBindings.isNotEmpty) {
      for (final binding in _uniformBindings.sampler2DBindings) {
        final name = binding.name;
        final texture =
            _sampleTextures[_random.nextInt(_sampleTextures.length)];
        final image = await loadImageAsset(texture);
        if (image.isSuccess) {
          setState(() {
            _uniformTextureValues[name] = image.image!;
          });
        }
      }
    }
  }

  Future<void> _ensureSamplerTexturesBound() async {
    if (_uniformBindings.sampler2DBindings.isEmpty) return;

    final missingSamplerNames = _uniformBindings.sampler2DBindings
        .where((binding) => _uniformTextureValues[binding.name] == null)
        .map((binding) => binding.name)
        .toList(growable: false);

    if (missingSamplerNames.isEmpty) return;

    final fallbackImage = await _createSolidColorTexture();
    setState(() {
      for (final name in missingSamplerNames) {
        _uniformTextureValues[name] = fallbackImage;
      }
    });
  }

  Future<ui.Image> _createSolidColorTexture({
    int size = 2,
    Color color = Colors.black,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
      Paint()..color = color,
    );
    final picture = recorder.endRecording();
    return picture.toImage(size, size);
  }

  List<Widget> _buildControlItems() {
    return [
      Row(
        children: [
          const Text(
            'Shader: ',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
          Expanded(
            child: DropdownButton<String>(
              value: _selectedShaderAssetPath,
              dropdownColor: Colors.grey[800],
              style: const TextStyle(color: Colors.white),
              items: _availableShaders.entries.map((entry) {
                return DropdownMenuItem<String>(
                  value: entry.value,
                  child: Text(entry.key),
                );
              }).toList(),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  _selectedShaderAssetPath = newValue;
                  _updateSelectedShader();
                }
              },
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      const Text(
        'Widget Configuration:',
        style: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Fallback Color',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                DropdownButton<String>(
                  value: _selectedFallbackColorName,
                  dropdownColor: Colors.grey[850],
                  style: const TextStyle(color: Colors.white),
                  items: _fallbackColorOptions.keys
                      .map(
                        (name) => DropdownMenuItem<String>(
                          value: name,
                          child: Text(name),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _selectedFallbackColorName = value;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Enable Gesture Controls',
                style: TextStyle(color: Colors.white),
              ),
              value: _enableGestureControls,
              onChanged: (value) {
                setState(() {
                  _enableGestureControls = value;
                });
              },
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Show Overlay Child',
                style: TextStyle(color: Colors.white),
              ),
              subtitle: const Text(
                'Toggles the optional child parameter',
                style: TextStyle(color: Colors.white54),
              ),
              value: _showOverlayChild,
              onChanged: (value) {
                setState(() {
                  _showOverlayChild = value;
                });
              },
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Enable Adaptive Performance',
                style: TextStyle(color: Colors.white),
              ),
              value: _enableAdaptivePerformance,
              onChanged: (value) {
                setState(() {
                  _enableAdaptivePerformance = value;
                });
              },
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Limit Target Frame Rate',
                style: TextStyle(color: Colors.white),
              ),
              subtitle: const Text(
                'Controls targetFrameRate (null when disabled)',
                style: TextStyle(color: Colors.white54),
              ),
              value: _limitTargetFrameRate,
              onChanged: (value) {
                setState(() {
                  _limitTargetFrameRate = value;
                });
              },
            ),
            if (_limitTargetFrameRate)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Target FPS',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    DropdownButton<int>(
                      value: _targetFrameRate,
                      dropdownColor: Colors.grey[850],
                      style: const TextStyle(color: Colors.white),
                      items: const [15, 24, 30, 45, 60]
                          .map(
                            (fps) => DropdownMenuItem<int>(
                              value: fps,
                              child: Text('$fps'),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          _targetFrameRate = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Pause time',
                style: TextStyle(color: Colors.white),
              ),
              value: _paused,
              onChanged: (value) {
                setState(() {
                  _paused = value;
                });
              },
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Invert pan',
                style: TextStyle(color: Colors.white),
              ),
              value: _invertPan,
              onChanged: (value) {
                setState(() {
                  _invertPan = value;
                });
              },
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Double tap resets camera',
                style: TextStyle(color: Colors.white),
              ),
              value: _resetOnDoubleTap,
              onChanged: (value) {
                setState(() {
                  _resetOnDoubleTap = value;
                });
              },
            ),
            Row(
              children: [
                TextButton(
                  onPressed: _shaderController.resetCamera,
                  child: const Text('Reset camera'),
                ),
                TextButton(
                  onPressed: _shaderController.resetTime,
                  child: const Text('Reset time'),
                ),
              ],
            ),
            buildSlider('Time scale', _timeScale, 0.0, 3.0, (value) {
              setState(() {
                _timeScale = value;
              });
            }),
            buildSlider('Max zoom', _maxZoom, 1.0, 20.0, (value) {
              setState(() {
                _maxZoom = value;
              });
            }),
            buildSlider('Mouse Sensitivity', _mouseSensitivity, 0.0001, 1.0, (
              value,
            ) {
              setState(() {
                _mouseSensitivity = value;
              });
            }),
            buildSlider('Render Scale', _renderScale, 0.1, 1.0, (value) {
              setState(() {
                _renderScale = value;
                _adaptiveMinRenderScale = math.min(
                  _adaptiveMinRenderScale,
                  value,
                );
              });
            }),
            buildSlider(
              'Animation Duration (s)',
              _animationDurationSeconds,
              0.0,
              60.0,
              (value) {
                setState(() {
                  _animationDurationSeconds = value;
                });
              },
            ),
            buildSlider(
              'Gesture Throttle (ms)',
              _gestureThrottleMs,
              0.0,
              100.0,
              (value) {
                setState(() {
                  _gestureThrottleMs = value;
                });
              },
            ),
            buildSlider(
              'Adaptive Min Scale',
              _adaptiveMinRenderScale,
              0.1,
              _renderScale,
              (value) {
                setState(() {
                  _adaptiveMinRenderScale = value;
                });
              },
            ),
            buildSlider(
              'Adaptive Frame Budget (ms)',
              _adaptiveFrameBudgetMs,
              1.0,
              50.0,
              (value) {
                setState(() {
                  _adaptiveFrameBudgetMs = value;
                });
              },
            ),
            buildSlider(
              'Adaptive Interval (ms)',
              _adaptiveAdjustmentIntervalMs,
              0.0,
              2000.0,
              (value) {
                setState(() {
                  _adaptiveAdjustmentIntervalMs = value;
                });
              },
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      const Text(
        'Gesture State Callback:',
        style: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 8),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white24),
        ),
        child: Text(
          'mouse=(${_gestureMouseX.toStringAsFixed(2)}, ${_gestureMouseY.toStringAsFixed(2)})\n'
          'camera=(${_gestureCameraOffsetX.toStringAsFixed(2)}, ${_gestureCameraOffsetY.toStringAsFixed(2)})\n'
          'scale=${_gestureViewportScale.toStringAsFixed(3)}',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontFamily: 'monospace',
          ),
        ),
      ),
      const SizedBox(height: 16),
      if (_uniformBindings.floatBindings.isNotEmpty ||
          _uniformBindings.sampler2DBindings.isNotEmpty) ...[
        const Text(
          'Shader Uniforms:',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _uniformBindings
                .toNamesByType()
                .entries
                .map((entry) {
                  final type = entry.key;
                  final uniforms = entry.value.map((name) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 1),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              type,
                              style: const TextStyle(
                                color: Colors.lightBlue,
                                fontSize: 11,
                              ),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    );
                  });
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: uniforms.toList(growable: false),
                  );
                })
                .toList(growable: false),
          ),
        ),
        const SizedBox(height: 16),
      ],
      const Divider(),
      Row(
        children: [
          const Text(
            'Enable Controls: ',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
          Switch(
            value: _controlsEnabled,
            onChanged: (bool value) {
              setState(() {
                _controlsEnabled = value;
              });
            },
            activeThumbColor: Colors.blue,
          ),
        ],
      ),
      const SizedBox(height: 16),
      const Text(
        'Gesture Controls:',
        style: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white24),
        ),
        child: Text(
          '''Mouse: Hover to track cursor position
Pan: Click & drag to move camera
Zoom: Scroll or pinch to zoom in/out''',
          style: TextStyle(color: Colors.white, fontSize: 12),
          textAlign: TextAlign.start,
        ),
      ),
      const SizedBox(height: 16),
      if (_uniformFloatValues.isNotEmpty)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _generateRandomProperties();
                      _generateRandomTextures();
                    },
                    icon: const Icon(Icons.shuffle),
                    label: const Text('Random'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 40),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _resetToDefaultProperties,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reset'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 40),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Shader Properties:',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _uniformFloatValues.entries
                    .map((entry) {
                      final propertyName = entry.key;
                      final propertyData = entry.value;

                      final defaultVal = propertyData.defaultValue;
                      final minVal = propertyData.min;
                      final maxVal = propertyData.max;
                      final val = propertyData.value;
                      final valueText =
                          '${val.toStringAsFixed(2)} [default:${defaultVal.toStringAsFixed(2)}, min:${minVal.toStringAsFixed(2)}, max:${maxVal.toStringAsFixed(2)}]';

                      if (_controlsEnabled) {
                        return buildSlider(propertyName, val, minVal, maxVal, (
                          customValue,
                        ) {
                          setState(() {
                            _uniformFloatValues[propertyName] = entry.value
                                .copyWith(value: customValue);
                          });
                        });
                      }

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 1),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                propertyName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                valueText,
                                style: const TextStyle(
                                  color: Colors.lightBlue,
                                  fontSize: 11,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ],
                        ),
                      );
                    })
                    .toList(growable: false),
              ),
            ),
          ],
        ),
    ];
  }

  Widget _buildControlsList({ScrollController? controller}) {
    return ListView(
      controller: controller,
      padding: const EdgeInsets.all(16),
      children: _buildControlItems(),
    );
  }

  Widget _buildShaderDisplayPanel({
    EdgeInsetsGeometry margin = const EdgeInsets.all(16),
  }) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white24),
        borderRadius: BorderRadius.circular(8),
      ),
      child: _loading
          ? const SizedBox()
          : ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: RomanticShaderWidget(
                shaderAssetPath: _selectedShaderAssetPath,
                uniforms: _buildShaderUniforms(),
                fallbackColor: _selectedFallbackColor,
                enableGestureControls: _enableGestureControls,
                controller: _shaderController,
                timeScale: _timeScale,
                paused: _paused,
                invertPan: _invertPan,
                maxZoom: _maxZoom,
                resetOnDoubleTap: _resetOnDoubleTap,
                pauseWhenInactive: true,
                onGestureUpdate:
                    (
                      mouseX,
                      mouseY,
                      cameraOffsetX,
                      cameraOffsetY,
                      viewportScale,
                    ) {
                      setState(() {
                        _gestureMouseX = mouseX;
                        _gestureMouseY = mouseY;
                        _gestureCameraOffsetX = cameraOffsetX;
                        _gestureCameraOffsetY = cameraOffsetY;
                        _gestureViewportScale = viewportScale;
                      });
                    },
                uniformBindings: _uniformBindings,
                mouseSensitivity: _mouseSensitivity,
                animationDuration: _animationDuration,
                gestureThrottleDuration: _gestureThrottleDuration,
                renderScale: _renderScale,
                targetFrameRate: _limitTargetFrameRate
                    ? _targetFrameRate
                    : null,
                enableAdaptivePerformance: _enableAdaptivePerformance,
                adaptiveFrameBudget: _adaptiveFrameBudget,
                adaptiveMinRenderScale: _adaptiveMinRenderScale,
                adaptiveAdjustmentInterval: _adaptiveAdjustmentInterval,
                child: _showOverlayChild
                    ? Align(
                        alignment: Alignment.topLeft,
                        child: Container(
                          margin: const EdgeInsets.all(12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Overlay child active',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                    : null,
              ),
            ),
    );
  }

  Future<void> _showCompactControlsSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      builder: (sheetContext) {
        return SafeArea(
          child: DraggableScrollableSheet(
            initialChildSize: 0.78,
            minChildSize: 0.45,
            maxChildSize: 0.95,
            expand: false,
            builder: (context, scrollController) {
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black,
                  border: Border.all(color: Colors.white24),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Shader Controls',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white),
                            onPressed: () => Navigator.of(sheetContext).pop(),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Colors.white24),
                    Expanded(
                      child: _buildControlsList(controller: scrollController),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Romantic Shader Widget Demo'),
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < _compactLayoutBreakpoint;
          if (!isCompact) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildControlsList()),
                Expanded(flex: 2, child: _buildShaderDisplayPanel()),
              ],
            );
          }

          return Stack(
            children: [
              Positioned.fill(
                child: _buildShaderDisplayPanel(
                  margin: const EdgeInsets.all(12),
                ),
              ),
              Positioned(
                top: 16,
                right: 16,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.black87,
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white24),
                  ),
                  onPressed: () => _showCompactControlsSheet(context),
                  icon: const Icon(Icons.tune),
                  label: const Text('Controls'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
