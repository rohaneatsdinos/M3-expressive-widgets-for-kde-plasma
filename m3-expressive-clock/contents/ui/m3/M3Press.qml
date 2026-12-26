import "."

// Bounce for anything you can press: use "value" as its scale and set "down".
M3Spring {
    property bool down: false
    target: down ? 0.92 : 1
    stiffness: 500
    damping: M3Motion.looseDamping
    onDownChanged: if (!down) kick(-2.5 * M3Motion.bounciness)
}
