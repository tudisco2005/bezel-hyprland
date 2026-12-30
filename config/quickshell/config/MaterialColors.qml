pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import QtCore
import Quickshell
import Quickshell.Io

Singleton {
    id: m3colors
    property string filePath: Directories.generatedMaterialThemePath
    property alias colors: colorsJsonAdapter
    property bool ready: false

    FileView {
        id: colorsFileView
        path: m3colors.filePath
        watchChanges: true
        onLoaded: m3colors.ready = true
        onFileChanged: colorsFileView.reload()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                console.warn("MaterialColors: colors.json not found, writing defaults")
                writeAdapter()
            } else {
                console.error("MaterialColors: failed to load colors.json:", error)
            }
        }

        JsonAdapter {
            id: colorsJsonAdapter

            // === Default scheme: bezel (same values as colorschemes/bezel-dark.json) ===
            property string background: "#080b0d"
            property string error: "#f07178"
            property string error_container: "#4a1f22"
            property string inverse_on_surface: "#1a2224"
            property string inverse_primary: "#7a5a14"
            property string inverse_surface: "#dfe4e5"
            property string on_background: "#dfe4e5"
            property string on_error: "#2a0a0c"
            property string on_error_container: "#ffdad6"
            property string on_primary: "#1a1405"
            property string on_primary_container: "#e6b450"
            property string on_primary_fixed: "#1a1405"
            property string on_primary_fixed_variant: "#5a4310"
            property string on_secondary: "#0d2126"
            property string on_secondary_container: "#9fd3dc"
            property string on_secondary_fixed: "#0d2126"
            property string on_secondary_fixed_variant: "#1f3640"
            property string on_surface: "#dfe4e5"
            property string on_surface_variant: "#b9c3c5"
            property string on_tertiary: "#14200a"
            property string on_tertiary_container: "#cdeab0"
            property string on_tertiary_fixed: "#14200a"
            property string on_tertiary_fixed_variant: "#3a5224"
            property string outline: "#899395"
            property string outline_variant: "#3a4446"
            property string primary: "#e6b450"
            property string primary_container: "#2b2616"
            property string primary_fixed: "#f3d79b"
            property string primary_fixed_dim: "#e6b450"
            property string scrim: "#000000"
            property string secondary: "#9fd3dc"
            property string secondary_container: "#1f3640"
            property string secondary_fixed: "#c4e8ee"
            property string secondary_fixed_dim: "#9fd3dc"
            property string shadow: "#000000"
            property string source_color: "#e6b450"
            property string surface: "#0f1416"
            property string surface_bright: "#2e3739"
            property string surface_container: "#1a2224"
            property string surface_container_high: "#232c2e"
            property string surface_container_highest: "#2e3739"
            property string surface_container_low: "#151c1e"
            property string surface_container_lowest: "#05080a"
            property string surface_dim: "#080b0d"
            property string surface_tint: "#e6b450"
            property string surface_variant: "#3a4446"
            property string tertiary: "#9ece6a"
            property string tertiary_container: "#2c3d1c"
            property string tertiary_fixed: "#cdeab0"
            property string tertiary_fixed_dim: "#9ece6a"
        }
    }

    function reload() {
        colorsFileView.reload()
    }
}