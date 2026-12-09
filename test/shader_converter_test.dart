import 'package:flutter_test/flutter_test.dart';
import 'package:romantic_shader_widget/utils/shader_converter.dart';

import 'dart:convert';

void main() {
  group('ShaderConverter', () {
    test('converts shadertoy-style mainImage to Flutter main', () {
      const source = '''
#version 300 es
uniform vec3 iResolution;
uniform vec4 iMouse;
const float speed = 0.03;

void mainImage(out vec4 color, in vec2 fragCoord) {
  color = vec4(fragCoord.xy / iResolution.xy, speed, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(
        output.shaderSource,
        contains('#include <flutter/runtime_effect.glsl>'),
      );
      expect(output.shaderSource, contains('precision highp float;'));
      expect(output.shaderSource, contains('out vec4 fragColor;'));
      expect(output.shaderSource, contains('void main()'));
      expect(output.shaderSource, contains('mainImage(fragColor, fragCoord);'));
      expect(output.shaderSource, contains('uniform float iResolutionX;'));
      expect(output.shaderSource, contains('uniform float iResolutionY;'));
      expect(output.shaderSource, contains('uniform float iMouseX;'));
      expect(output.shaderSource, contains('uniform float iMouseY;'));
      expect(output.shaderSource, contains('uniform float speed;'));
      expect(output.shaderSource, isNot(contains('#version')));

      final speed = output.floatProperties['speed'];
      expect(speed, isNotNull);
      expect(speed!.defaultValue, 0.03);
    });

    test('injects iChannel sampler uniforms when referenced', () {
      const source = '''
void main() {
  vec2 uv = FlutterFragCoord().xy;
  vec4 color = texture(iChannel0, uv / vec2(1280.0, 720.0));
  fragColor = color;
}
''';

      final output = ShaderConverter().convert(source);
      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, contains('uniform sampler2D iChannel0;'));
    });

    test('injects sampler uniform for generic texture input', () {
      const source = '''
void main() {
  vec2 uv = FlutterFragCoord().xy / vec2(512.0, 512.0);
  fragColor = texture(inputTexture, uv);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, contains('uniform sampler2D inputTexture;'));
    });

    test('normalizes texture(sampler, coord, bias) to simple sampling', () {
      const source = '''
void main() {
  vec2 uv = FlutterFragCoord().xy / vec2(1280.0, 720.0);
  vec4 color = texture(iChannel0, uv, -99.0);
  fragColor = color;
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, contains('texture(iChannel0, uv)'));
      expect(
        output.shaderSource,
        isNot(contains('texture(iChannel0, uv, -99.0)')),
      );
    });

    test('injects multiple iChannel uniforms in sorted order', () {
      const source = '''
void main() {
  vec2 uv = FlutterFragCoord().xy / vec2(1280.0, 720.0);
  vec4 a = texture(iChannel2, uv);
  vec4 b = texture(iChannel0, uv);
  fragColor = a + b;
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      final shader = output.shaderSource;
      final i0 = shader.indexOf('uniform sampler2D iChannel0;');
      final i2 = shader.indexOf('uniform sampler2D iChannel2;');
      expect(i0, isNonNegative);
      expect(i2, isNonNegative);
      expect(i0 < i2, isTrue);
    });

    test('replaces gl_FragCoord and gl_FragColor with Flutter equivalents', () {
      const source = '''
void main() {
  vec2 uv = gl_FragCoord.xy / vec2(1000.0, 1000.0);
  gl_FragColor = vec4(uv, 0.0, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, contains('_rswFragCoord().xy'));
      expect(
        output.shaderSource,
        contains('return vec2(fc.x, iResolutionY - fc.y);'),
      );
      expect(output.shaderSource, contains('fragColor = vec4'));
      expect(output.shaderSource, isNot(contains('gl_FragCoord')));
      expect(output.shaderSource, isNot(contains('gl_FragColor')));
    });

    test('replaces iChannelResolution references for Flutter float resolution uniforms', () {
      const source = '''
void main() {
  vec2 uv = FlutterFragCoord().xy / iChannelResolution[0].xy;
  fragColor = texture(iChannel0, uv);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, contains('vec2(iResolutionX, iResolutionY)'));
      expect(output.shaderSource, isNot(contains('iChannelResolution[0].xy')));
    });

    test(
      'removes iChannelResolution declarations and rewrites all swizzles',
      () {
        const source = '''
uniform vec3 iChannelResolution[4];

void main() {
  vec3 ch0 = iChannelResolution[0];
  float w = iChannelResolution[1].x;
  vec2 uv = iChannelResolution[2].yz;
  fragColor = vec4(ch0.xy + vec2(w) + uv, 0.0, 1.0);
}
''';

        final output = ShaderConverter().convert(source);

        expect(output.hasErrors, isFalse);
        expect(
          output.shaderSource,
          isNot(contains('uniform vec3 iChannelResolution[4];')),
        );
        expect(
          output.shaderSource,
          contains('vec3 ch0 = vec3(iResolutionX, iResolutionY, 1.0);'),
        );
        expect(output.shaderSource, contains('float w = iResolutionX;'));
        expect(
          output.shaderSource,
          contains('vec2 uv = vec2(iResolutionY, 1.0);'),
        );
        expect(output.shaderSource, isNot(contains('iChannelResolution')));
      },
    );

    test(
      'rewrites generic vec array uniform names, not only iChannelResolution',
      () {
        const source = '''
uniform vec3 uResArray[4];

void main() {
  vec3 a = uResArray[0];
  vec2 b = uResArray[1].xy;
  float c = uResArray[2].z;
  fragColor = vec4(a.xy + b + vec2(c), 0.0, 1.0);
}
''';

        final output = ShaderConverter().convert(source);

        expect(output.hasErrors, isFalse);
        expect(
          output.shaderSource,
          isNot(contains('uniform vec3 uResArray[4];')),
        );
        expect(
          output.shaderSource,
          contains('vec3 a = vec3(iResolutionX, iResolutionY, 1.0);'),
        );
        expect(
          output.shaderSource,
          contains('vec2 b = vec2(iResolutionX, iResolutionY);'),
        );
        expect(output.shaderSource, contains('float c = 1.0;'));
        expect(output.shaderSource, isNot(contains('uResArray')));
      },
    );

    test('keeps existing main function without adding wrapper', () {
      const source = '''
void main() {
  vec2 uv = FlutterFragCoord().xy / vec2(800.0, 600.0);
  fragColor = vec4(uv, 0.0, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(
        output.shaderSource,
        isNot(contains('mainImage(fragColor, fragCoord);')),
      );
      expect(output.shaderSource, contains('void main()'));
    });

    test(
      'rewrites iResolution and iMouse usage to converter float uniforms',
      () {
        const source = '''
uniform vec3 iResolution;
uniform vec4 iMouse;

void mainImage(out vec4 color, in vec2 fragCoord) {
  vec2 uv = fragCoord / iResolution.xy;
  color = vec4(uv, iMouse.x, 1.0);
}
''';

        final output = ShaderConverter().convert(source);

        expect(output.hasErrors, isFalse);
        expect(
          output.shaderSource,
          contains('vec2(iResolutionX, iResolutionY)'),
        );
        expect(output.shaderSource, contains('iMouseX'));
        expect(
          output.shaderSource,
          isNot(contains('uniform vec3 iResolution;')),
        );
        expect(output.shaderSource, isNot(contains('uniform vec4 iMouse;')));
      },
    );

    test('rewrites iResolution and iMouse z/w swizzles to safe fallbacks', () {
      const source = '''
void main() {
  float r = iResolution.z;
  float m = iMouse.w;
  fragColor = vec4(r, m, 0.0, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, contains('float r = 1.0;'));
      expect(output.shaderSource, contains('float m = 0.0;'));
      expect(output.shaderSource, isNot(contains('iResolution.')));
      expect(output.shaderSource, isNot(contains('iMouse.')));
    });

    test('rewrites iDate usage without adding vec4 uniform', () {
      const source = '''
void main() {
  float t = iDate.w;
  vec4 d = iDate;
  fragColor = vec4(t + d.w, 0.0, 0.0, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, isNot(contains('uniform vec4 iDate;')));
      expect(output.shaderSource, isNot(contains('iDate.w')));
      expect(output.shaderSource, isNot(contains('iDate;')));
      expect(output.shaderSource, contains('float t = iTime;'));
      expect(
        output.shaderSource,
        contains('vec4 d = vec4(0.0, 0.0, 0.0, iTime);'),
      );
    });

    test('strips commented Shadertoy header declarations safely', () {
      const source = '''
uniform vec3      iResolution;           // viewport resolution (in pixels)
uniform vec4      iMouse;                // mouse xyzw
uniform vec4      iDate;                 // date/time
uniform vec3      iChannelResolution[4]; // channel resolution
uniform samplerXX iChannel0..3;          // input channel. XX = 2D/Cube

void main() {
  vec2 uv = FlutterFragCoord().xy / iResolution.xy;
  vec2 mr = iMouse.xy;
  float t = iDate.w;
  vec2 cr = iChannelResolution[0].xy;
  fragColor = vec4(uv + mr + cr + vec2(t), 0.0, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(
        output.shaderSource,
        isNot(contains('uniform vec3      iResolution;')),
      );
      expect(output.shaderSource, isNot(contains('uniform vec4      iMouse;')));
      expect(output.shaderSource, isNot(contains('uniform vec4      iDate;')));
      expect(
        output.shaderSource,
        isNot(contains('uniform samplerXX iChannel0..3;')),
      );
      expect(output.shaderSource, contains('uniform sampler2D iChannel0;'));
      expect(output.shaderSource, contains('uniform sampler2D iChannel1;'));
      expect(output.shaderSource, contains('uniform sampler2D iChannel2;'));
      expect(output.shaderSource, contains('uniform sampler2D iChannel3;'));
      expect(output.shaderSource, isNot(contains('iChannelResolution[0].xy')));
      expect(output.shaderSource, isNot(contains('iResolution.xy')));
      expect(output.shaderSource, isNot(contains('iMouse.xy')));
      expect(output.shaderSource, isNot(contains('iDate.w')));
    });

    test('rewrites iFrame int uniform usage to iTime-derived expression', () {
      const source = '''
uniform int iFrame;

void main() {
  float f = float(iFrame);
  fragColor = vec4(vec3(f), 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, isNot(contains('uniform int iFrame;')));
      expect(output.shaderSource, isNot(contains('iFrame')));
      expect(
        output.shaderSource,
        contains('float f = float(int(iTime * 60.0));'),
      );
    });

    test('removes Shadertoy default runtime uniforms from output', () {
      const source = '''
uniform float iTimeDelta;
uniform float iFrameRate;
uniform float iSampleRate;
uniform float iChannelTime[4];

void main() {
  float dt = iTimeDelta;
  float fps = iFrameRate;
  float sr = iSampleRate;
  float ct = iChannelTime[2];
  fragColor = vec4(dt + fps + sr + ct, 0.0, 0.0, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, isNot(contains('uniform float iTimeDelta;')));
      expect(output.shaderSource, isNot(contains('uniform float iFrameRate;')));
      expect(
        output.shaderSource,
        isNot(contains('uniform float iSampleRate;')),
      );
      expect(
        output.shaderSource,
        isNot(contains('uniform float iChannelTime')),
      );

      expect(output.shaderSource, contains('float dt = (1.0 / 60.0);'));
      expect(output.shaderSource, contains('float fps = 60.0;'));
      expect(output.shaderSource, contains('float sr = 44100.0;'));
      expect(output.shaderSource, contains('float ct = iTime;'));
    });

    test('normalizes duplicate Flutter header declarations', () {
      const source = '''
#include <flutter/runtime_effect.glsl>
precision highp float;
out vec4 fragColor;

void main() {
  fragColor = vec4(1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      final shader = output.shaderSource;
      expect(
        RegExp(r'#include <flutter/runtime_effect\.glsl>')
            .allMatches(shader)
            .length,
        1,
      );
      expect(RegExp(r'precision highp float;').allMatches(shader).length, 1);
      expect(RegExp(r'out vec4 fragColor;').allMatches(shader).length, 1);
    });

    test('errors when no main and no mainImage entrypoint exist', () {
      const source = '''
float helper(float x) {
  return x * x;
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isTrue);
      expect(
        output.issues.any(
          (issue) =>
              issue.isError &&
              issue.message.contains('Missing main() or mainImage()'),
        ),
        isTrue,
      );
    });

    test('errors for empty shader source', () {
      final output = ShaderConverter().convert('   ');

      expect(output.hasErrors, isTrue);
      expect(output.issues.single.message, contains('Shader source is empty'));
    });

    test('flags varying as unsupported', () {
      const source = '''
varying vec2 vUv;
void main() {
  fragColor = vec4(vUv, 0.0, 1.0);
}
''';

      final output = ShaderConverter().convert(source);
      expect(output.hasErrors, isTrue);
      expect(
        output.issues.any(
          (issue) => issue.isError && issue.message.contains('varying'),
        ),
        isTrue,
      );
    });

    test('rewrites textureLod to simple texture sampling fallback', () {
      const source = '''
void main() {
  vec2 uv = FlutterFragCoord().xy / vec2(1280.0, 720.0);
  fragColor = textureLod(iChannel0, uv, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(
        output.shaderSource,
        contains('texture(iChannel0, vec2((uv).x, 1.0 - (uv).y))'),
      );
      expect(output.shaderSource, isNot(contains('textureLod(')));
    });

    test('supports liquid_glass-style texture uniform workflow', () {
      const source = '''
vec3 sampleWithNoise(vec2 uv, float mipLevel) {
  return textureLod(iChannel0, uv, mipLevel - 1.0).rgb;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
  vec2 uv = fragCoord / iResolution.xy;
  vec3 baseTex = texture(iChannel0, uv).rgb;
  vec3 blurred = sampleWithNoise(uv, 2.0);
  fragColor = vec4(mix(baseTex, blurred, vec3(0.5)), 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, contains('uniform sampler2D iChannel0;'));
      expect(output.shaderSource, isNot(contains('textureLod(')));
      expect(
        output.shaderSource,
        contains('texture(iChannel0, vec2((uv).x, 1.0 - (uv).y))'),
      );
    });

    test('rewrites texelFetch to normalized texture sampling fallback', () {
      const source = '''
void main() {
  ivec2 uv = ivec2(0, 0);
  fragColor = vec4(texelFetch(iChannel0, uv, 0).xyz, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(
        output.shaderSource,
        contains(
          'texture(iChannel0, vec2(((vec2(uv) + 0.5) / vec2(iResolutionX, iResolutionY)).x, 1.0 - ((vec2(uv) + 0.5) / vec2(iResolutionX, iResolutionY)).y))',
        ),
      );
      expect(output.shaderSource, isNot(contains('texelFetch(')));
    });

    test(
      'rewrites texelFetch bitmask coords using inferred power-of-two size',
      () {
        const source = '''
void main() {
  ivec2 uv = ivec2(10, 12);
  fragColor = vec4(texelFetch(iChannel0, (uv + ivec2(1, 0)) & 255, 0).xyz, 1.0);
}
''';

        final output = ShaderConverter().convert(source);

        expect(output.hasErrors, isFalse);
        expect(
          output.shaderSource,
          contains(
            'texture(iChannel0, vec2(((vec2(uv + ivec2(1, 0)) + 0.5) / 256.0).x, 1.0 - ((vec2(uv + ivec2(1, 0)) + 0.5) / 256.0).y))',
          ),
        );
        expect(output.shaderSource, isNot(contains('texelFetch(')));
      },
    );

    test('rewrites tanh calls to exp-based fallback', () {
      const source = '''
void main() {
  vec3 col = vec3(1.0, 2.0, 3.0);
  fragColor = vec4(tanh(col * col), 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, isNot(contains('tanh(')));
      expect(output.shaderSource, contains('exp(-2.0 * (col * col))'));
    });

    test('rewrites dFdx/dFdy calls to compatibility fallback', () {
      const source = '''
void main() {
  float sdf = 1.0;
  vec2 g = vec2(dFdx(sdf), dFdy(sdf));
  fragColor = vec4(g, 0.0, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, contains('vec2 g = vec2(1e-4, 1e-4);'));
      expect(output.shaderSource, isNot(contains('dFdx(sdf)')));
      expect(output.shaderSource, isNot(contains('dFdy(sdf)')));
    });

    test('rewrites float-indexed for loops to int-indexed loops', () {
      const source = '''
void main() {
  vec3 col = vec3(0.0);
  for(float i = 0.0; i<10.0; i++) {
    col += vec3(0.1);
  }
  for(float j = 0.0, f = 2.0; j<4.0; j++, f *= 1.5) {
    col += vec3(f);
  }
  fragColor = vec4(col, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, isNot(contains('for(float')));
      expect(
        output.shaderSource,
        contains('for(int i = 0; i < int(10.0); i++)'),
      );
      expect(
        output.shaderSource,
        contains('for(int j = 0; j < int(4.0); j++)'),
      );
      expect(
        output.shaderSource,
        contains('float f = 2.0 * pow(1.5, float(j));'),
      );
    });

    test('rewrites no-brace dual-float loop to web-safe block loop', () {
      const source = '''
  void main() {
    vec3 p = vec3(0.0);
    for(float j = 0.0, f = 5.0; j<8.0; j++, f *= 1.8)
      p += vec3(1.0) / f;
    fragColor = vec4(p, 1.0);
  }
  ''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, isNot(contains('for(float j = 0.0, f =')));
      expect(
        output.shaderSource,
        contains('for(int j = 0; j < int(8.0); j++)'),
      );
      expect(
        output.shaderSource,
        contains('float f = 5.0 * pow(1.8, float(j));'),
      );
    });

    test('rewrites sampler2D function parameters for web compatibility', () {
      const source = '''
vec3 TexCube( sampler2D sam, in vec3 p, in vec3 n ) {
  vec3 x = texture(sam, p.yz).xzy;
  return x;
}

void main() {
  vec3 v = TexCube(iChannel0, vec3(1.0), vec3(1.0));
  fragColor = vec4(v, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, isNot(contains('sampler2D sam')));
      expect(
        output.shaderSource,
        contains('vec3 TexCube(in vec3 p, in vec3 n)'),
      );
      expect(output.shaderSource, isNot(contains('TexCube(iChannel0,')));
      expect(output.shaderSource, contains('TexCube(vec3(1.0), vec3(1.0))'));
      expect(
        output.shaderSource,
        contains('texture(iChannel0, vec2((p.yz).x, 1.0 - (p.yz).y))'),
      );
    });

    test(
      'rewrites compact mat2(a,b,vec2) constructor for parser compatibility',
      () {
        const source = '''
void mainImage(out vec4 O, vec2 F)
{
  float i = .2;
  vec2 d = vec2(-1, 1);
  vec2 b = F - i * d;
  vec2 c = F * mat2(1, 1, d / (.1 + i / dot(b, b)));
  O = vec4(c, 0.0, 1.0);
}
''';

        final output = ShaderConverter().convert(source);

        expect(output.hasErrors, isFalse);
        expect(output.shaderSource, isNot(contains('mat2(1, 1, d /')));
        expect(
          output.shaderSource,
          contains(
            'mat2(1.0, 1.0, (d / (.1 + i / dot(b, b))).x, (d / (.1 + i / dot(b, b))).y)',
          ),
        );
      },
    );

    test('rewrites compact mat2(vec4-expression) constructor', () {
      const source = '''
void mainImage(out vec4 O, vec2 F)
{
  vec2 c = vec2(1.0);
  float i = 1.0;
  vec2 v = c * mat2(cos(vec4(0, 1, 2, 3))) / i;
  O = vec4(v, 0.0, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, isNot(contains('mat2(cos(vec4')));
      expect(
        output.shaderSource,
        contains(
          'mat2((cos(vec4(0, 1, 2, 3))).x, (cos(vec4(0, 1, 2, 3))).y, (cos(vec4(0, 1, 2, 3))).z, (cos(vec4(0, 1, 2, 3))).w)',
        ),
      );
    });

    test('downgrades global const matrix declarations to non-const', () {
      const source = '''
const float a = 1.0;
const float b = 2.0;
const mat2 m = mat2(a, 0.0, 0.0, b);

void main() {
  vec2 v = vec2(1.0) * m;
  fragColor = vec4(v, 0.0, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, contains('uniform float a;'));
      expect(output.shaderSource, contains('uniform float b;'));
      expect(output.shaderSource, contains('mat2 m = mat2(a, 0.0, 0.0, b);'));
      expect(output.shaderSource, isNot(contains('const mat2 m =')));
    });

    test('rewrites empty-init for loop for SkSL compatibility', () {
      const source = '''
void main() {
  int i = 0;
  vec2 v = vec2(0.0);
  for(; i < 9; i++) {
    v += vec2(0.1);
  }
  fragColor = vec4(v, 0.0, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, isNot(contains('for(;')));
      expect(
        output.shaderSource,
        contains('for(int __flt_for_init = 0; i < 9; i++)'),
      );
    });

    test('rewrites post-increment compact loop to canonical counted loop', () {
      const source = '''
void main() {
  float i = 0.2;
  vec2 v = vec2(0.0);
  vec2 w = vec2(0.0);
  for(; i++<9.; w += 1.+sin(v))
    v += .7 * sin(v.yx * i + 1.0) / i + .5;
  fragColor = vec4(v + w, 0.0, 1.0);
}
''';

      final output = ShaderConverter().convert(source);

      expect(output.hasErrors, isFalse);
      expect(output.shaderSource, isNot(contains('for(; i++<9.;')));
      expect(output.shaderSource, contains('for(int __flt_loop_idx = 0;'));
      expect(output.shaderSource, contains('float __flt_loop_old = i;'));
      expect(output.shaderSource, contains('i += 1.0;'));
      expect(output.shaderSource, contains('if (!(__flt_loop_old < 9.))'));
      expect(output.shaderSource, contains('w += 1.+sin(v);'));
    });

    test(
      'generates flat float-only properties with const defaults preserved',
      () {
        const source = '''
const float speed = 0.03;
uniform float intensity;
void main() {
  vec2 uv = FlutterFragCoord().xy / vec2(1280.0, 720.0);
  vec4 c = texture(inputTexture, uv);
  fragColor = vec4(c.rgb * speed * intensity, 1.0);
}
''';

        final output = ShaderConverter().convert(source);
        final propertiesJson =
            jsonDecode(output.propertiesJson()) as Map<String, dynamic>;

        expect(output.hasErrors, isFalse);
        expect(propertiesJson.containsKey('speed'), isTrue);
        expect(propertiesJson.containsKey('intensity'), isTrue);
        expect(propertiesJson.containsKey('inputTexture'), isTrue);
        expect(propertiesJson['inputTexture'], {'type': 'sampler2D'});

        final speed = propertiesJson['speed'] as Map<String, dynamic>;
        expect(speed['defaultValue'], 0.03);

        final intensity = propertiesJson['intensity'] as Map<String, dynamic>;
        expect(intensity['defaultValue'], 1.0);
      },
    );

    test('exports expanded iChannel placeholders as sampler properties', () {
      const source = '''
uniform samplerXX iChannel0..3;
void main() {
  vec2 uv = FlutterFragCoord().xy / vec2(1280.0, 720.0);
  fragColor = texture(iChannel2, uv);
}
''';

      final output = ShaderConverter().convert(source);
      final propertiesJson =
          jsonDecode(output.propertiesJson()) as Map<String, dynamic>;

      expect(output.hasErrors, isFalse);
      expect(propertiesJson['iChannel0'], {'type': 'sampler2D'});
      expect(propertiesJson['iChannel1'], {'type': 'sampler2D'});
      expect(propertiesJson['iChannel2'], {'type': 'sampler2D'});
      expect(propertiesJson['iChannel3'], {'type': 'sampler2D'});
    });
  });
}
