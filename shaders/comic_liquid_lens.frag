#include <flutter/runtime_effect.glsl>

// ImageFilter.shader supplies these uniforms directly from the live backdrop.
uniform vec2 u_size;
uniform sampler2D u_backdrop;
out vec4 frag_color;

void main() {
  vec2 uv = FlutterFragCoord().xy / u_size;
  vec2 p = uv * 2.0 - 1.0;
  float radius = length(p);
  // Restrain distortion to the rim; the centre stays optically quiet so
  // illustration and re-rendered lettering remain easy to read.
  float rim = smoothstep(0.58, 1.15, radius);
  vec2 refracted = clamp(uv - p * rim * 0.009, vec2(0.0), vec2(1.0));
  #ifdef IMPELLER_TARGET_OPENGLES
    refracted.y = 1.0 - refracted.y;
  #endif
  frag_color = texture(u_backdrop, refracted);
}
