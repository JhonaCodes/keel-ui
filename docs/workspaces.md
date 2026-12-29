# Workspaces y Logic Explorer en Keel UI

## Navegación

El menú principal incluye Logic Explorer encima de Workspaces. Abrilo desde una sesión o elegí un proyecto en la cabecera. El proyecto puede estar sin asignar. Para mapas grandes, usá el segundo selector de la cabecera para entrar por carpetas. Cada carpeta conserva su historial y la ruta de los archivos sigue siendo relativa a la raíz del repositorio. Desde MCP usá inputs.folder con esa ruta. Usá Coding rules para inspeccionar las fuentes locales y el botón de recarga para redescubrirlas. La vista del mapa recuerda selección, posición, zoom y ramas por proyecto y origen. La guía de [Logic Explorer](logic-explorer.md) describe la instrumentación para capturas y eventos.

Al elegir un proyecto se leen sus reglas asignadas en Keel y archivos locales de la raíz, incluyendo AGENTS.md, CLAUDE.md, convenciones del repositorio, instrucciones de GitHub y reglas de Cursor y Claude. Las reglas de Keel conservan su activación original. Keel incorpora los textos locales breves al comenzar el turno de proyecto. Los textos largos y las instrucciones por ruta se consultan por nombre y página con la acción MCP coding. La lista indica las fuentes omitidas por tamaño, enlaces externos, formato o posibles credenciales. El registro de selección guarda nombres y huellas. No ejecuta archivos de reglas.

## Administración

En Workspaces elegí una organización o creá una con su propietario GitHub. Solo una coincidencia exacta activa la detección. Repositories permite fijar, desvincular o restablecer la detección. Al cambiar la identidad del origen, se invalida la preferencia anterior. El cambio de ámbito requiere otra sesión para evitar continuar con la conversación anterior. Las memorias previas quedan en el almacenamiento anterior. Las asignaciones no modifican los grupos visuales.

En Permissions configurá los alias de proveedor, referencias a conocimiento, reglas adicionales y nombres del almacén seguro. Los nombres autorizados controlan las referencias que Keel inyecta en el turno administrado. No pegues valores en estos campos. El acceso de un CLI a su propia cuenta del sistema es independiente. Los interruptores de mapa, catálogo y consultas de PR se pueden revertir. Las operaciones del sistema fuera de Keel no quedan controladas por estas preferencias.

Para NUI, seleccioná el clon autorizado de nuimarkets/nui-workspace. La sincronización verifica la URL y descarga master en una referencia Git separada. Lee AGENTS.base.md y docs/INDEX.md del mismo commit. No modifica el checkout. Sin conexión se conserva la copia verificada. La primera carga requiere una fuente disponible. Sessions distingue preparación, inicio del proceso y entrega de reglas por MCP. Una entrega no demuestra comprensión. La omisión del hook duplicado depende de evidencia previa para ese proveedor, repositorio y huella. Si cambia la base se vuelve a evaluar.

Las publicaciones detectadas en una sesión NUI pasan por revisión humana. El resumen incluye rama, revisión, archivos, descripción y operación. La comprobación de merge usa el PR y repositorio declarados y requiere activar consultas de PR, un gh autenticado, aprobación, estado limpio, checks y ausencia de hilos pendientes. El control depende de las operaciones visibles al proveedor. No es una barrera del sistema operativo para scripts arbitrarios.

## Catálogo y consumo

Probá git.status en Tools. Para una operación general usá catalog.compose con el ejemplo precargado. Las recetas se validan con datos ficticios, se versionan localmente y no contienen los textos de entrada. Solo se sugieren hasta tres herramientas pertinentes por consulta. La ejecución de una herramienta nativa desde el panel no requiere una llamada al modelo.

En el panel de herramientas oficiales revisá los efectos, las referencias solicitadas y los permisos nuevos antes de autorizar. El comando se ejecuta desde una copia temporal fijada a la revisión en macOS. La autorización y la ejecución son acciones separadas. Revocá el permiso desde la misma ficha. Ante un resultado incierto comprobá el efecto antes de reintentar. Los scripts incompatibles con el aislamiento deben mantenerse bloqueados.

Usage muestra los turnos registrados por Core y el historial local del catálogo. Se comparan muestras con tarea, modelo, revisión y caché equivalentes. Las diferencias expresan variación observada, no una atribución causal. Las cifras no reportadas por el proveedor no acreditan ahorro.

## Pruebas y publicación

1. Ejecutar en Keel Core las pruebas de workspace_access, context_mcp, claude_turn_context, project_memory, project_turn_token_trim y step_context. Publicar Core con CI omitida y actualizar el pin de keel_core.
2. En Keel UI ejecutar `flutter test --no-pub test/workspaces test/workspace_tools test/logic_discovery test/logic_explorer_ui test/assistant_mcp`. Las pruebas usan repositorios temporales y perfiles simulados. Para el piloto con cuentas autorizadas comprobar nui-app y con-app en Sessions, una sesión por proveedor, y contrastar un proyecto personal sin fuentes corporativas. No lanzar actualizaciones de equipo para probar la navegación.
3. Verificar la versión en pubspec.yaml y ejecutar localmente `bash scripts/build_macos_release.sh --no-bump --output-dir RUTA`. Verificar firma y DMG, conservar la app anterior y comparar el identificador del proceso y de las sesiones antes y después de la sustitución.
