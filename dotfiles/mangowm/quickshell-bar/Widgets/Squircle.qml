import QtQuick
import QtQuick.Shapes

// A squircle: a rectangle whose corners are superellipse quadrants rather than
// circular arcs, giving the continuous-curvature corner Apple uses.
//
// Each corner is a single cubic Bézier whose handle length is fitted so the
// curve passes through the superellipse's 45° point. That is visually
// indistinguishable from the true curve at bar sizes, and -- unlike the old
// 80-point JS polyline -- it is a handful of plain bindings: nothing is rebuilt
// in script while the pill or panel animates, and the CurveRenderer draws the
// cubics directly on the GPU.
//
// `exponent` controls the corner: 2 is exactly a circular round-rect, higher
// values push the curve toward the corner. 4 is the usual squircle.
//
// Optionally grows a popover tail out of the top edge. When `tailHeight > 0`
// the body starts at y = tailHeight and the tail occupies the strip above it.
// The tail flares into the edge with concave fillets and ends in a rounded tip.
Item {
    id: root

    property color fillColor: "black"
    property color borderColor: "transparent"
    property real borderWidth: 0
    property real radius: 16
    property real exponent: 4

    property real tailHeight: 0
    property real tailWidth: 22
    property real tailX: width / 2

    // ---- Derived geometry ----------------------------------------------------
    readonly property real _top: Math.max(0, tailHeight)
    readonly property real _r: Math.max(0, Math.min(radius, width / 2, (height - _top) / 2))
    // Handle length as a fraction of r: (8/3)(2^(-1/n) - 1/2). n = 2 gives the
    // familiar 0.5523 circle constant; n = 4 gives ~0.909.
    readonly property real _k: (8 / 3) * (Math.pow(2, -1 / Math.max(2, exponent)) - 0.5)
    readonly property real _h: _r * (1 - _k)   // distance of each handle from the corner

    readonly property bool _hasTail: _top > 0 && tailWidth > 0
    readonly property real _half: _hasTail ? tailWidth / 2 : 0
    readonly property real _tx: Math.max(_r + _half, Math.min(width - _r - _half, tailX))
    readonly property real _tipY: _hasTail ? 0 : _top

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.fillColor
            strokeColor: root.borderWidth > 0 ? root.borderColor : "transparent"
            strokeWidth: root.borderWidth
            joinStyle: ShapePath.RoundJoin

            startX: 0
            startY: root._top + root._r

            // top-left
            PathCubic {
                x: root._r; y: root._top
                control1X: 0; control1Y: root._top + root._h
                control2X: root._h; control2Y: root._top
            }

            // tail (degenerates to points on the edge when there is none)
            PathLine { x: root._tx - root._half; y: root._top }
            PathCubic {
                x: root._tx; y: root._tipY
                control1X: root._tx - root._half * 0.45; control1Y: root._top
                control2X: root._tx - root._half * 0.30; control2Y: root._tipY
            }
            PathCubic {
                x: root._tx + root._half; y: root._top
                control1X: root._tx + root._half * 0.30; control1Y: root._tipY
                control2X: root._tx + root._half * 0.45; control2Y: root._top
            }

            // top-right
            PathLine { x: root.width - root._r; y: root._top }
            PathCubic {
                x: root.width; y: root._top + root._r
                control1X: root.width - root._h; control1Y: root._top
                control2X: root.width; control2Y: root._top + root._h
            }

            // bottom-right
            PathLine { x: root.width; y: root.height - root._r }
            PathCubic {
                x: root.width - root._r; y: root.height
                control1X: root.width; control1Y: root.height - root._h
                control2X: root.width - root._h; control2Y: root.height
            }

            // bottom-left
            PathLine { x: root._r; y: root.height }
            PathCubic {
                x: 0; y: root.height - root._r
                control1X: root._h; control1Y: root.height
                control2X: 0; control2Y: root.height - root._h
            }

            PathLine { x: 0; y: root._top + root._r }
        }
    }
}
