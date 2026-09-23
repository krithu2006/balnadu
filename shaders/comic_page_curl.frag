#version 460 core
#include <flutter/runtime_effect.glsl>
uniform vec2 uSize;
uniform float uProgress;
uniform vec3 uPaper;
uniform sampler2D uLeaf;
uniform sampler2D uUnder;
out vec4 fragColor;

const float pi = 3.14159265359;
vec4 sheet(vec2 point) {
  vec2 uv = point * uSize.x / uSize;
  if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
    return vec4(0.0);
  }
  return texture(uLeaf, uv);
}
vec4 over(vec4 top, vec4 bottom) {
  return top + bottom * (1.0 - top.a);
}
vec4 reverse(vec2 point, float shade) {
  // Preserve the sheet silhouette, never copy lettering through the paper.
  float alpha = sheet(point).a;
  return vec4(uPaper * shade * alpha, alpha);
}
void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  float p = clamp(uProgress, 0.0, 1.0);
  if (p <= 0.0) { fragColor = texture(uLeaf, uv); return; }
  if (p >= 1.0) { fragColor = texture(uUnder, uv); return; }
  float lift = sin(pi * p);
  float r = max(0.001, 0.075 * lift);
  // A gently tilted cylinder bends the complete captured sheet continuously.
  // All distances use page-width units so portrait pages do not stretch it.
  vec2 point = uv * uSize / uSize.x;
  vec2 normal = normalize(vec2(1.0, 0.075 * lift));
  vec2 origin = vec2(1.0 - p, 0.5 * uSize.y / uSize.x);
  float d = dot(point - origin, normal);
  vec4 result = texture(uUnder, uv);
  result.rgb *= 1.0 - 0.16 * lift *
      exp(-max(d - r, 0.0) / (r * 0.7 + 0.003));
  if (d < 0.0) {
    result = over(sheet(point), result);
    result = over(reverse(point + normal * (pi * r - 2.0 * d), 0.99), result);
  } else if (d <= r) {
    float angle = asin(clamp(d / r, 0.0, 1.0));
    vec4 face = sheet(point + normal * (r * angle - d));
    face.rgb *= 1.0 - 0.15 * pow(sin(angle), 3.0);
    result = over(face, result);
    result = over(reverse(point + normal * (r * (pi - angle) - d),
        0.99 - 0.16 * pow(sin(angle), 4.0)), result);
  }
  fragColor = result;
}
