pragma ComponentBehavior: Bound
import QtQuick
import "../DCommon/Common" as Physics
import "../Services/DesignTokens.js" as Design

Physics.SpringMotion {
    id: spring
    property bool reduceMotion: false
    reducedMotion: reduceMotion
    stiffness: Design.tokens.motion.springs.spatial.stiffness
    damping: Design.tokens.motion.springs.spatial.damping
    mass: Design.tokens.motion.springs.spatial.mass
}
