#include <flutter/runtime_effect.glsl>
#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif
uniform float iTime;
uniform float iResolutionX;
uniform float iResolutionY;
uniform float iMouseX;
uniform float iMouseY;
uniform float viewportScale;
out vec4 fragColor;

vec2 _rswFragCoord() {
  vec2 fc = FlutterFragCoord();
  return vec2(fc.x, iResolutionY - fc.y);
}

void mainImage( out vec4 c, vec2 p ) {

    // set position
    vec2 v = vec2(iResolutionX, iResolutionY);
    p = (p-v*.5)*.4 / v.y;
    // breathing effect
    p += p * sin(dot(p, p)*20.-iTime) * .04;

    // accumulate color
    c *= 0.;
    for (float i = .5 ; i < 8. ; i++)

        // fractal formula and rotation
        p = abs(2.*fract(p-.5)-1.) * mat2((cos(.01*(iTime+iMouseX*.1)*i*i + .78*vec4(1,7,3,1))).x, (cos(.01*(iTime+iMouseX*.1)*i*i + .78*vec4(1,7,3,1))).y, (cos(.01*(iTime+iMouseX*.1)*i*i + .78*vec4(1,7,3,1))).z, (cos(.01*(iTime+iMouseX*.1)*i*i + .78*vec4(1,7,3,1))).w),

        // coloration
        c += exp(-abs(p.y)*5.) * (cos(vec4(2,3,1,0)*i)*.5+.5);

    // palette
    c.gb *= .5;

}

void main() {
  vec2 fragCoord = _rswFragCoord().xy;
  mainImage(fragColor, fragCoord);
}
