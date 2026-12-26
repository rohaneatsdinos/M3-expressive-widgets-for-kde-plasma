import "."

// Smooth expressive press feedback: generous depth, silky flowing release, zero abrupt dip.
M3Spring {
    property bool down: false
    target: down ? 0.89 : 1
    stiffness: down ? 360 : 320
    damping: down ? M3Motion.squeezeDamping : M3Motion.pressDamping
    epsilon: 0.003
}
