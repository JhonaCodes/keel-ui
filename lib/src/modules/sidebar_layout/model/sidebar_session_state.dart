/// Cómo está una sesión, ya decidido para dibujarla.
///
/// `SessionStatus.running` significa ABIERTA, no «ejecutando»: quien ejecuta
/// es `Session.isRunning`. Este enum ya junta las dos cosas.
enum SidebarSessionState { finished, working, failed, idle }
