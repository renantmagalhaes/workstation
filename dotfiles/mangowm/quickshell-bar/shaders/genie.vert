#version 440
// Lamp-style "pour" for the island popovers.
//
// The panel is drawn as a column of horizontal strips (GridMesh 1 x N). Each
// strip opens on its own schedule: strips far from the mouth (the bottom)
// lead, strips at the mouth (the top) follow, so mid-animation the panel is a
// funnel that widens downward out of the chip. Reversed, it gets pulled back
// into the chip top-first.

layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;

layout(location = 0) out vec2 coord;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;  // 0 = in the chip, 1 = open; may overshoot past 1
    float anchorX;   // centre of the mouth, item px
    float mouth;     // width of the mouth, item px
    float lag;       // 0..1, how far the bottom strips lead the top ones
    float itemW;
    float itemH;
};

out gl_PerVertex { vec4 gl_Position; };

void main() {
    coord = qt_MultiTexCoord0;
    vec2 uv = qt_MultiTexCoord0;

    float t = progress;
    float tc = clamp(t, 0.0, 1.0);

    // Per-strip progress, eased with smootherstep (zero velocity *and*
    // acceleration at both ends) so each strip eases in and out of the funnel
    // with no visible kink where it finishes.
    float s = clamp((tc - (1.0 - uv.y) * lag) / (1.0 - lag), 0.0, 1.0);
    s = s * s * s * (s * (s * 6.0 - 15.0) + 10.0);

    float mouthX = anchorX + (uv.x - 0.5) * mouth;
    float x = mix(mouthX, uv.x * itemW, s);

    // Height grows out of the mouth; an overshooting progress stretches it a
    // touch past full length, which is the "spring" in the open.
    float reach = mix(0.12, 1.0, t);
    float y = uv.y * itemH * reach;

    gl_Position = qt_Matrix * vec4(x, y, 0.0, 1.0);
}
