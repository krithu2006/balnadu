#version 460 core
#include <flutter/runtime_effect.glsl>
uniform vec2 uSize;
uniform float uProgress;
uniform vec3 uPaper;
uniform sampler2D uLeaf;
uniform sampler2D uUnder;
out vec4 fragColor;

// Approved broad-edge cylinder; internal constant, never a reader setting.
const float curlWidth = 0.13;
const float pi = 3.14159265359;
vec4 front(float x, float y) {
  return texture(uLeaf, vec2(clamp(x, 0.0, 1.0), y));
}
vec4 back(float x, float y, float shade) {
  return vec4(mix(uPaper, front(x,y).rgb, 0.055) * shade, 1.0);
}
void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  float p = clamp(uProgress, 0.0, 1.0);
  if (p <= 0.0) { fragColor = texture(uLeaf, uv); return; }
  if (p >= 1.0) { fragColor = texture(uUnder, uv); return; }
  float r = max(0.002, curlWidth * sin(pi * p));
  float b = 1.0 - p;
  float d = uv.x - b;
  vec4 result = texture(uUnder, uv);
  result.rgb *= 1.0 - 0.22 * sin(pi * p) *
      exp(-max(d-r, 0.0) / (r * 1.1 + 0.008));
  if (d < 0.0) {
    result = front(uv.x, uv.y);
    float source = 2.0 * b + pi * r - uv.x;
    if (source >= b + pi * r && source <= 1.0) {
      result = back(source, uv.y, 0.98);
    }
  } else if (d <= r) {
    float angle = asin(clamp(d / r, 0.0, 1.0));
    float source = b + r * angle;
    if (source >= 0.0 && source <= 1.0) {
      result = front(source, uv.y);
      result.rgb *= 0.98 - 0.20 * pow(sin(angle), 3.0);
    }
    float reverseSource = b + r * (pi - angle);
    if (reverseSource >= 0.0 && reverseSource <= 1.0) {
      result = back(reverseSource, uv.y,
          0.98 - 0.23 * pow(sin(angle), 4.0) + 0.035 * sin(2.0 * angle));
    }
  }
  fragColor = result;
}
