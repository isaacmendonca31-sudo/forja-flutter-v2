#version 460 core
#include <flutter/runtime_effect.glsl>

precision mediump float;

// Port do shader de js/gradient.js do PWA, com a fumaça mais presente:
// limiares mais baixos e cor de destaque mais forte, para o redemoinho
// aparecer através dos cards translúcidos como no PWA.
uniform vec2 r;
uniform float t;
uniform vec3 hi;
uniform vec3 deep;
uniform float rb;

out vec4 fragColor;

float h(vec2 p) {
  return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float n(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x),
             mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
  float v = 0.0;
  float a = 0.5;
  for (int i = 0; i < 5; i++) {
    v += a * n(p);
    p = p * 2.03 + vec2(7.1, 3.7);
    a *= 0.5;
  }
  return v;
}

vec3 hue(float x) {
  return clamp(abs(mod(x * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void main() {
  vec2 uv = FlutterFragCoord().xy / r;
  uv.y = 1.0 - uv.y; // no WebGL a origem é embaixo
  vec2 p = (uv - 0.5) * vec2(r.x / r.y, 1.0) * 1.7;
  float d = length(p);
  float a = 0.75 * sin(t * 0.11) + (1.25 - d) * 1.35;
  p = mat2(cos(a), -sin(a), sin(a), cos(a)) * p;
  vec2 q = vec2(fbm(p + t * 0.045), fbm(p + vec2(5.2, 1.3) - t * 0.037));
  float f = fbm(p + 2.1 * q);
  vec3 base = vec3(0.031, 0.035, 0.043);
  vec3 acc = mix(hi, hue(fract(t * 0.03 + f * 0.6)), rb);
  vec3 col = mix(base, deep * 1.6, smoothstep(0.15, 0.65, f));
  col = mix(col, acc * 0.95, smoothstep(0.35, 0.9, f * f * 1.7 + q.x * 0.4) * 0.9);
  col *= 1.0 - 0.25 * smoothstep(0.3, 1.3, d);
  col += (h(FlutterFragCoord().xy + t) - 0.5) * 0.012;
  fragColor = vec4(col, 1.0);
}
