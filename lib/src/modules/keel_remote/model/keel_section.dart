/// Las partes de la sección Keel, una por entrada del menú de la izquierda.
enum KeelSection {
  approvals,
  history,
  connection,
  thisMachine,
  machines,
  tickets,
  remoteSessions,
  tasks,
  serverChat,
  approvalRules;

  /// Lo que necesita la sesión de keel-api para mostrarse.
  bool get needsSignIn => switch (this) {
    KeelSection.history ||
    KeelSection.machines ||
    KeelSection.tickets ||
    KeelSection.remoteSessions ||
    KeelSection.tasks ||
    KeelSection.serverChat => true,
    KeelSection.approvals ||
    KeelSection.connection ||
    KeelSection.thisMachine ||
    KeelSection.approvalRules => false,
  };
}
