/// Cómo está una tarea del plan: hecha, corriendo ahora, pendiente, falló
/// (su paso del flujo terminó en error) o descartada por el usuario.
enum PlanTaskStatus { done, running, pending, failed, discarded }
