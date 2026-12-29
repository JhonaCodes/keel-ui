# Keel UI · Logic Explorer

## Alcance y evidencia

El mapa se separa por workspace, proyecto y ruta canónica del checkout. El analizador de Dart recorre el árbol sintáctico local. Sigue condiciones, guardas, resultados, componentes con eventos y llamadas. Una referencia por nombre único o un tipo de servicio deducido por el nombre del método llevan evidencia inferida. Los archivos de prueba asociados por identificador indican referencias, sin garantizar cobertura ni ejecución. En JS, JSX, TS, TSX y Rust se infieren condiciones numéricas y booleanas simples. El mapa indica cobertura parcial en estos casos.

Cada actualización compara el contenido de cada archivo con su huella guardada. Solo los archivos nuevos o modificados requieren análisis sintáctico. Los errores transitorios conservan el fragmento verificado anterior con una advertencia. Se omiten enlaces simbólicos, dependencias, código generado habitual y archivos de más de 512 KiB. El análisis se limita a 2.000 archivos y termina tras el primer archivo que alcance 1.800 nodos. Un resultado truncado se indica como parcial.

Keel conserva hasta doce revisiones de comportamiento desde el primer análisis en su almacenamiento local. Cambiar espacios, líneas o asociaciones de pruebas actualiza ubicaciones sin generar otra revisión. Las versiones detectadas llevan fecha de descubrimiento. La comparación es estructural y puede señalar refactorizaciones que cambien identificadores o rutas. Git se consulta localmente mediante objetos de árbol y blobs, sin cambiar la rama activa. Las referencias remotas disponibles son las que ya conoce el clon. El límite de lectura de una rama es 32 MiB de fuentes. Una ubicación histórica solo se abre cuando el contenido coincide con su huella de origen.

## Propuestas

Una expresión como `amount > 10000` permite previsualizar el cambio. El impacto incluye nodos anteriores y posteriores, posibles vistas, archivos y pruebas relacionados. La previsualización conserva las fuentes. Tras aplicar la propuesta, la verificación vuelve a analizar el proyecto y contrasta el predicado respaldado por código. Una equivalencia positiva se limita a ese predicado. Los efectos completos requieren revisar el diff y ejecutar las pruebas correspondientes. Una solicitud libre, una relación inferida o una ubicación sin evidencia suficiente quedan pendientes de verificación.

## Instrumentación local

1. Abrí el mapa de la revisión activa y copiá la ruta del adaptador. Keel crea un directorio privado por ámbito y revisión en `~/.keel/logic-adapters`. El archivo `manifest.json` enumera los identificadores disponibles.
2. Vinculá los eventos del runner a los identificadores de esa revisión. Emití exclusivamente eventos observados. Usá una cuenta de pruebas y ocultá datos personales antes de generar una captura.
3. Iniciá el productor desde la raíz de Keel UI. Pasá la ruta copiada en la variable `KEEL_LOGIC_ADAPTER`. El runner puede enviar una línea JSON por evento a la entrada estándar del productor.

```sh
dart lib/src/modules/logic_explorer/logic_producer.dart "$KEEL_LOGIC_ADAPTER"
```

El productor usa únicamente el SDK de Dart. Mientras la entrada esté abierta, renueva la señal de actividad cada 10 segundos. Keel considera desconectado el productor tras 30 segundos sin señal. El modo En vivo consulta la carpeta una vez por segundo. El historial local guarda las 16 trazas más recientes del ámbito. Cada revisión nueva necesita un manifiesto y una nueva conexión.

### Emisión desde un runner de Dart

Importá [el productor](../lib/src/modules/logic_explorer/logic_producer.dart) con `show LogicProducer`. Este ejemplo recibe las tramas de un runner instrumentado. El mismo identificador de ejecución permite publicar progresivamente el historial acumulado. Cada lista contiene los nodos observados simultáneamente.

```dart
Future<void> observe(
  String directory,
  String runId,
  Stream<List<String>> actualEvents,
) async {
  final producer = await LogicProducer.connect(directory);
  producer.start();
  final frames = <List<String>>[];
  try {
    await for (final simultaneousIds in actualEvents) {
      frames.add(simultaneousIds);
      await producer.trace(runId, frames);
    }
  } finally {
    producer.close();
  }
}
```

Desde otro lenguaje, enviá a la entrada estándar del proceso una línea con esta estructura. Reemplazá los marcadores con IDs del manifiesto obtenidos por el runner. El índice de error parte de cero.

```json
{"type":"trace","id":"run_42","frames":[["<evento>"],["<accion>","<otra_accion>"]],"errors":[1]}
```

Usá un identificador opaco nuevo por ejecución de hasta 80 caracteres alfanuméricos, guiones y guiones bajos. Cada traza admite hasta 512 pasos y 32 nodos simultáneos por paso. Las trazas contienen únicamente identificadores, secuencia y estado de error. Los mensajes con ámbito, revisión o nodos incompatibles se excluyen.

### Capturas vinculadas

Obtené el PNG de la herramienta de pruebas. En Flutter se puede usar `RenderRepaintBoundary.toImage` y `ImageByteFormat.png`. Para un componente dentro de la captura dividí sus coordenadas y dimensiones por el ancho y alto de la imagen, manteniendo ambas medidas en la misma escala. El origen es la esquina superior izquierda.

```dart
await producer.capture(pngBytes, {
  observedButtonId: [left / width, top / height, buttonWidth / width, buttonHeight / height],
});
```

El formato equivalente por entrada estándar es el siguiente.

```json
{"type":"capture","png":"<PNG en base64>","boxes":{"<id_del_componente>":[0.2,0.3,0.45,0.1]}}
```

El adaptador conserva la última captura por revisión en `capture.json`. Acepta hasta 512 regiones, 8 MiB de PNG, 8.192 píxeles por lado y 16 millones de píxeles en total. Las regiones deben quedar dentro de la imagen. Quien escribe en esa carpeta local puede aportar evidencia. Mantené el acceso limitado al runner de confianza. Para retirar la conexión cerrá el productor. Para eliminar las capturas locales borrá exclusivamente el directorio de la revisión que corresponda.

## Verificación reproducible

```sh
flutter test --no-pub test/logic_discovery -r expanded
```

Las pruebas incluyen un repositorio temporal, cambios pendientes durante la comparación, lectura histórica, actualización de límites, captura y trazas por revisión, aislamiento y un mapa de 301 archivos con 1.204 nodos. El test imprime las duraciones del primer análisis, la actualización incremental y 120.400 búsquedas. Los tiempos corresponden al modelo de datos y excluyen renderizado, generación de capturas y ejecución del proyecto observado.
