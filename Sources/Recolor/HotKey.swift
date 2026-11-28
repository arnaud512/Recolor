import Carbon

/// Global shortcuts through Carbon (no Accessibility permission needed).
final class HotKey {
    private static var actions: [UInt32: () -> Void] = [:]
    private static var handlerInstalled = false
    private var ref: EventHotKeyRef?

    init(id: UInt32, keyCode: Int, modifiers: Int, action: @escaping () -> Void) {
        HotKey.actions[id] = action
        if !HotKey.handlerInstalled {
            HotKey.handlerInstalled = true
            var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
                var key = EventHotKeyID()
                GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                  nil, MemoryLayout<EventHotKeyID>.size, nil, &key)
                HotKey.actions[key.id]?()
                return noErr
            }, 1, &spec, nil, nil)
        }
        RegisterEventHotKey(UInt32(keyCode), UInt32(modifiers), EventHotKeyID(signature: OSType(0x52434C52), id: id),
                            GetApplicationEventTarget(), 0, &ref)
    }
}
