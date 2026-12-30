pragma Singleton

import QtQuick
import Quickshell
import "SpringMath.js" as SpringMath

Singleton {
    function coefficients(stiffness, damping, mass, seconds) {
        if (typeof Quickshell.springCoefficients === "function")
            return Quickshell.springCoefficients(stiffness, damping, mass, seconds);
        return SpringMath.coefficients(stiffness, damping, mass, seconds);
    }

    function frameCoefficients(stiffness, damping, mass, frameTime) {
        if (typeof Quickshell.springFrameCoefficients === "function")
            return Quickshell.springFrameCoefficients(stiffness, damping, mass, frameTime);
        return SpringMath.coefficients(stiffness, damping, mass, frameTime);
    }
}
