/// Where an approval stands in keel-api: `pending` → `deciding` (the owner
/// decided, the node has not applied it yet) → `approved`, `denied` or
/// `failed`; `resolvedElsewhere` when it was answered on the node itself.
enum ApprovalStatus {
  pending('pending'),
  deciding('deciding'),
  approved('approved'),
  denied('denied'),
  failed('failed'),
  resolvedElsewhere('resolved_elsewhere');

  const ApprovalStatus(this.wire);

  /// How keel-api writes it.
  final String wire;

  /// A status this client does not know reads as failed, as keel-api reads
  /// one it never writes.
  static ApprovalStatus fromWire(Object? value) => values.firstWhere(
    (status) => status.wire == value,
    orElse: () => ApprovalStatus.failed,
  );
}
