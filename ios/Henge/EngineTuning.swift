import Foundation

/// One-time engine knobs (from core/machine.h HV_K_*), set before boot.
final class EngineTuning {
    static func apply() {
        // Defaults: block chaining on, superblocks off. A user can override via
        // the settings view, which writes henge_vm_knob.
        HengeLog.log("tune", "engine defaults applied")
    }
}
