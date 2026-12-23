import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../logic/rendimiento.dart';
import '../state/app_state.dart';

/// Guía de la app: qué significa cada columna, cómo se leen las alertas y
/// qué se ha medido de verdad. También muestra la versión y el autor.
class AyudaPage extends StatelessWidget {
  const AyudaPage({super.key, this.state});

  final AppState? state;

  @override
  Widget build(BuildContext context) {
    // La página es solo el contenido: la barra la pone quien la abre. Cuando
    // traía su propio Scaffold, al abrirse desde el menú salían dos barras.
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      children: <Widget>[
        _intro(),
        const SizedBox(height: 10),
        _glosario(),
        const SizedBox(height: 10),
        _cuandoJugar(),
        const SizedBox(height: 10),
        _patrones(),
        const SizedBox(height: 10),
        _colores(),
        const SizedBox(height: 10),
        _asesor(),
        const SizedBox(height: 10),
        _alertas(),
        const SizedBox(height: 10),
        _laboratorio(),
        const SizedBox(height: 10),
        _laboratorioFormulas(),
        const SizedBox(height: 10),
        _jugada(),
        const SizedBox(height: 10),
        _rendimiento(),
        const SizedBox(height: 10),
        _notificaciones(),
        const SizedBox(height: 10),
        _acerca(),
        const SizedBox(height: 10),
        _legal(),
      ],
    );
  }

  Widget _intro() {
    return _tarjeta(
      titulo: 'Cómo funciona la app',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const <Widget>[
          Text(
            'La app guarda los resultados de Pick 3 y Cash 3 de Florida, '
            'Georgia y New York desde 1988. Con esa base calcula atrasos, '
            'frecuencias, cuadrantes y secuencias, y muestra un resumen en '
            'cada pestaña.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Ninguna combinación está garantizada: cada sorteo es independiente '
            'del anterior. Lo que verás son regularidades del pasado, útiles '
            'para elegir con criterio y no para asegurar un premio.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _glosario() {
    const filas = <({String termino, String significado, String uso})>[
      (
        termino: 'Frec',
        significado: 'Cuántas veces ha salido en el histórico filtrado.',
        uso: 'Sirve para ver hábitos, no para decidir solo con eso.',
      ),
      (
        termino: 'Atr.',
        significado: 'Sorteos que lleva sin salir (atraso actual).',
        uso: 'Cuánto lleva sin salir. No lo acerca al próximo sorteo: el '
            'sorteo no tiene memoria.',
      ),
      (
        termino: 'Máx',
        significado: 'Mayor atraso que ha tenido históricamente.',
        uso: 'Si el atraso actual se acerca al máximo, es un aviso.',
      ),
      (
        termino: 'Med.',
        significado: 'Mediana de sus saltos: lo que suele tardar en volver.',
        uso: 'Se compara el atraso con esta mediana, no con un promedio. '
            'Es una descripción, no un pronóstico.',
      ),
      (
        termino: 'Próx.',
        significado: 'Sorteos estimados para que vuelva a salir.',
        uso: 'Estimación descriptiva de su vuelta. La probabilidad real '
            'sigue siendo 1 %.',
      ),
      (
        termino: 'DC',
        significado: 'Desviación de la espera: probabilidad acumulada de '
            'que ya hubiera salido.',
        uso: 'Mide lo raro de la racha, no la probabilidad de que salga '
            'ahora.',
      ),
      (
        termino: 'Estado',
        significado: 'Resumen del atraso: FRÍO, NORMAL, ALTO, CRÍTICO, '
            'EXTREMO.',
        uso: 'CRÍTICO y EXTREMO son los que conviene vigilar.',
      ),
      (
        termino: '⚡',
        significado: 'El atraso llegó al percentil 80 de su propia historia.',
        uso: 'Marca de racha larga. No significa que esté por salir.',
      ),
      (
        termino: 'Punt.',
        significado: 'Puntaje combinado de frecuencia, atraso y DC.',
        uso: 'Ordena la tabla: los primeros son los más "cargados".',
      ),
    ];

    return _tarjeta(
      titulo: 'Qué significa cada columna',
      hijo: Column(
        children: <Widget>[
          for (final fila in filas)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          fila.termino,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          fila.significado,
                          style: const TextStyle(fontSize: 11.5, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 2, top: 3),
                    child: Text(
                      fila.uso,
                      style: const TextStyle(
                        fontSize: 10.5,
                        height: 1.35,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cuandoJugar() {
    return _tarjeta(
      titulo: 'Cómo leer los atrasos',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const <Widget>[
          Text(
            'Ninguna columna de la tabla anuncia el próximo sorteo. Estas marcas '
            'describen lo que ya pasó; sirven para elegir cobertura, no para '
            'elegir el fijo ganador.',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
          SizedBox(height: 8),
          _Punto(
            titulo: 'Atraso cerca de la mediana (Med.)',
            texto: 'Está en su ritmo habitual. Ni frío ni caliente: normal.',
          ),
          _Punto(
            titulo: 'Atraso por encima del percentil 80 (⚡)',
            texto: 'Su racha ya es más larga que el 80 % de las suyas. Sigue '
                'teniendo 1 % de salir: la racha larga no lo acerca.',
          ),
          _Punto(
            titulo: 'Atraso por encima del percentil 95',
            texto: 'Racha excepcional. Se marca porque es rara de ver, no '
                'porque esté a punto de quebrarse.',
          ),
          _Punto(
            titulo: 'Cuadrante dominante',
            texto: 'El cuadrante con más salidas en los últimos 50 sorteos. '
                'Medido sobre 64.032 sorteos rinde 25,22 % frente al 25 % '
                'esperado: diferencia de 0,22 puntos, sin significación.',
          ),
          _Punto(
            titulo: 'Serie sugerida',
            texto: 'Una decena con peso dentro del cuadrante. Sirve para '
                'repartir una cobertura de 10 fijos; no aumenta la esperanza.',
          ),
        ],
      ),
    );
  }

  Widget _alertas() {
    return _tarjeta(
      titulo: 'Alertas y notificaciones',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const <Widget>[
          Text(
            'La campana de arriba reúne las alertas: serie sugerida y atrasos '
            'fulminantes. Cada predicción se guarda sola en Prdcn, con alerta o '
            'sin ella, para que puedas comprobar después si acertó o falló: ese '
            'registro es la única forma honesta de saber si una marca sirve.',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Limpiar el panel solo vacía la campana: las predicciones siguen '
            'en Prdcn con su jugada y su resultado. En el historial puedes '
            'borrar una predicción concreta con el botón de la papelera, sin '
            'tocar las demás.',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'El historial de Prdcn queda copiado en '
            'Descargas/vtablasppl/Prdcn.json. Ese archivo sobrevive a una '
            'desinstalación: al abrir la app se lee y se juntan las '
            'predicciones que falten. Para escribir en Descargas la app pide '
            'una vez el permiso de almacenamiento; si no se concede, sigue '
            'guardando su copia interna.',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _laboratorio() {
    return _tarjeta(
      titulo: 'El laboratorio (icono del matraz)',      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const <Widget>[
          Text(
            'Tiene dos herramientas separadas a propósito.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Buscador de métodos: prueba 40 familias de métodos sobre el '
            'histórico y las mide todas con la misma vara. Descubre con el 60 % '
            'más antiguo de los datos y confirma con el 40 % que no usó. '
            'Después corrige por la cantidad de intentos: buscar 40 cosas y '
            'quedarse con la mejor es una máquina de inventar señales.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Puedes analizar solo el año en curso y el anterior, o tres o cinco '
            'años. La pantalla avisa de lo que esa ventana puede ver: con dos '
            'años no se distingue una diferencia menor de dos puntos. Una '
            'ventana corta que no ve el efecto tampoco puede descartarlo.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Estrategia óptima: con tu capital y tu meta, los fijos que más '
            'acercan y el techo que nadie puede cruzar. Con pago menor que 100 '
            'la probabilidad de llegar nunca supera capital/meta.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Cómo se usan juntas: Predicción da los fijos del próximo sorteo; '
            'el Laboratorio dice si alguno de los 40 métodos medidos se aparta '
            'del azar en la ventana que elijas y cuántos fijos conviene cubrir '
            'con tu capital; Jugada traduce eso a dinero. Si el buscador no '
            'encuentra nada —hoy no encuentra nada—, la jugada que queda es la '
            'que fija la cuenta, no la que promete un método.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
        ],
      ),
    );
  }

  /// Guía del laboratorio de fórmulas: cómo se arma la fórmula con bloques,
  /// cómo se dibuja el patrón en la rejilla y cómo se ejecuta la búsqueda.
  Widget _laboratorioFormulas() {
    return _tarjeta(
      titulo: 'El laboratorio de fórmulas (menú → Laboratorio de fórmulas)',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const <Widget>[
          Text(
            'Es un buscador independiente del de patrones: aquí la condición '
            'se arma con bloques, como en los editores por bloques clásicos, '
            'y la fórmula entera actúa de filtro sobre el histórico. La '
            'pantalla tiene cuatro zonas: la rejilla arriba, la mesa de '
            'trabajo al centro, la paleta de bloques al costado derecho y el '
            'botón de búsqueda abajo.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'La rejilla de referencia es una vista en miniatura de la vista '
            'por turnos: cada fila es un turno de una semana (fila 1 Día, '
            'fila 2 Tarde y, en Georgia, fila 3 Noche) con sus siete días '
            'de la semana. Toca casillas para dibujar el patrón que la '
            'fórmula mirará, mantén apretada una casilla para arrastrarla '
            'a la mesa, y suma o quita filas con los botones + y −. La '
            'rejilla se pliega con la flecha para dejarle todo el sitio a '
            'la mesa.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'La mesa se lee de arriba abajo, como un programa: primero las '
            'Declaraciones, luego las Condiciones y al final las Acciones. '
            'Los huecos punteados aceptan bloques: arrástralos desde la '
            'paleta o toca el hueco para elegir uno de una hoja rápida. Los '
            'bloques con parámetro se editan tocándolos: un número, la '
            'referencia de una casilla, el operador, la función o las veces '
            'de Repetir. La papelera de la esquina borra lo que le arrastres '
            'y la bandeja guarda bloques sueltos que aún no usas.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Declaraciones: aquí se crean variables con nombre y la '
            'operación que las calcula. Arrastra el bloque Definir variable '
            'tantas veces como necesites: cada una nueva arranca con el '
            'siguiente nombre libre (x, y, z…) y se renombra tocándola. Arma '
            'su expresión con los mismos bloques de siempre: definir '
            'x = A1.1 + C1.1. Cada declaración corre en cada aparición, de '
            'arriba abajo, antes de las condiciones; una puede usar las '
            'variables declaradas antes que ella. Las variables aparecen '
            'después en la categoría Variables de la paleta y en la hoja '
            'rápida, listas para arrastrarlas a cualquier hueco, y su valor '
            'se muestra en cada tarjeta de resultado.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'El bloque Si (categoría Control) es la operación de control de '
            'las declaraciones: si la condición se cumple entrega lo de '
            'Entonces y si no, lo de Si no. Se arrastra dentro del hueco de '
            'cualquier declaración. Ejemplo completo: declarar '
            'x = C1.1 + C3.1; declarar y = si(x ≤ 9, x, x − 10); condición '
            'y = C5.1. Así y recorta la suma a un dígito y la condición '
            'compara ese dígito con la quinta casilla, exactamente el '
            'razonamiento del filtro clásico C1 + C3 = C5 pero con el'
            'descarte de la decena ya hecho en la declaración.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Condiciones: es el filtro en sí. Puedes poner varias filas: '
            'cada una es una comparación o una lógica completa y entre ellas '
            'se lee el conector y / o —tócalo para cambiarlo. Con y se '
            'exigen todas; con o basta con que alguna se cumpla. Ejemplo '
            'clásico: fila 1 (C1 + C3) = C5; si además quieres que el ancla '
            'sea par, agrega la fila 2 con es par(C1) y únelas con y. Sin '
            'condiciones la búsqueda no corre.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Un bloque de casilla se puede leer entero (el fijo de dos '
            'dígitos) o por dígito: A1 es el fijo completo, A1.1 el primer '
            'dígito y A1.2 el segundo. En Funciones está inverso, que '
            'voltea las cifras del fijo: el inverso de 34 es 43 y el de 05 '
            'es 50. Se usa como cualquier otra función: arrastra inverso( ) y '
            'ponle dentro la casilla o el valor.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Acciones, explicadas a fondo: las acciones NO filtran; son lo '
            'que la fórmula hace con las apariciones que ya aceptaron las '
            'condiciones. Corren de arriba abajo, solo en las aceptadas, y '
            'hay dos: Marcar casilla y Calcular valor.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Marcar casilla apunta a una casilla del patrón (arrástrale una '
            'casilla de la rejilla o toca su ficha para cambiarla). En la '
            'ventana de resultados esa casilla queda en ámbar en cada '
            'aparición aceptada, con el fijo que salió ese día. Sirve para '
            'seguir una casilla concreta mientras estudias el patrón: es el '
            'objetivo del buscador de patrones, traído acá.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Calcular valor produce un número con nombre por aparición: '
            'calcula suma = A1 + C1 y en cada tarjeta aceptada verás '
            '«suma: 7». Su expresión usa los mismos bloques y puede leer las '
            'variables declaradas. Con muchas apariciones, el resumen de '
            'arriba agrupa los valores de cada cálculo (y los fijos '
            'marcados) de más a menos repetido, con su barra y porcentaje.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Validar compila la fórmula sin ejecutarla y avisa de huecos sin '
            'llenar, variables sin declarar o condiciones que no comparan. '
            'Buscar con la fórmula abre la hoja de filtros —loterías, '
            'turnos, mismo día de la semana, mismo día del mes y mantener '
            'aspecto— y muestra la condición en texto (por ejemplo '
            '(C1 + C3) = C5) con sus declaraciones. La búsqueda dibuja el '
            'patrón que forman las casillas usadas por la fórmula y lo corre '
            'por el histórico: el patrón no tiene que caer en la posición '
            'exacta donde se dibujó; como en el buscador de patrones, la '
            'figura entera se corre al ancla de cada sorteo y conserva su '
            'forma y sus distancias. Con mantener aspecto solo cuentan las '
            'apariciones donde la figura cabe entera dentro de la semana, '
            'sin cruzar su borde. Cada sorteo que pasa los filtros recibe su '
            'rejilla y evalúa la condición.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'La ventana de resultados sale como la de patrones '
            'encontrados: arriba el dibujo en su rejilla de referencia —'
            'solo la figura pintada, sin fijos, como el «Patrón dibujado» '
            'de patrones— y el conteo; debajo, de la más nueva a la más '
            'vieja, solo las coincidencias —los sorteos donde la fórmula '
            'se cumplió— con la misma rejilla ya con sus fijos reales. '
            'Cada fila es una semana y a su lado va un bloque de columnas '
            'por cada turno que el dibujo usa, solo esos: un dibujo de '
            'un solo turno nunca sale con banda doble. Las rechazadas y '
            'las de error quedan solo en el conteo de arriba, no en la '
            'lista, igual que la ventana de patrones solo muestra las que '
            'encontró. Cada lotería se busca en sus propios turnos: '
            'Florida y New York no tienen Noche, y las casillas que allá '
            'no existen quedan sin valor, sin inventar nada.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Las fórmulas se guardan con el icono del disquete y se abren '
            'con la carpeta; las creadas por el editor anterior se convierten '
            'al formato de bloques al abrirlas. Como toda la app: son un '
            'estudio del pasado, no una promesa de premio.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _jugada() {
    return _tarjeta(
      titulo: 'La pestaña Jugada',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const <Widget>[
          Text(
            'Es la pestaña de dinero, no de adivinanzas. Ahí se configura lo '
            'que paga la banca, se ve cuánto rinde cada tipo de jugada, cuánto '
            'aguanta una banca y qué dicen las pruebas sobre el histórico.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'La cuenta que manda: con pago 80 y 100 casillas, cada peso jugado '
            'devuelve 80 centavos. Es igual jugando 1 fijo que 40. Lo único '
            'que cambia el resultado esperado es el pago de la banca.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Por eso la app ya no llama «ventaja» a una diferencia de medio '
            'punto: con 60.000 sorteos medidos ninguna estrategia se aparta '
            'del azar, y todas rinden entre −18,7 % y −21,2 %.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _rendimiento() {
    return _tarjeta(
      titulo: 'Rendimiento medido',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Medido sobre $kSorteosAuditados sorteos reales, cortando el '
            'historial en cada jugada. "Azar" es lo que se esperaría si el '
            'sorteo no tuviera memoria.',
            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 10),
          for (final estrategia in kEstrategiasMedidas)
            _barraEstrategia(estrategia),
          const SizedBox(height: 6),
          const Divider(height: 18),
          const Text(
            'Por método (todo el histórico)',
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          for (final metodo in kRendimientoMetodos)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 34,
                    child: Text(
                      metodo.sigla,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      metodo.nombre,
                      style: const TextStyle(fontSize: 10.5),
                    ),
                  ),
                  Text(
                    '${metodo.primera.toStringAsFixed(2)} % · '
                    '${metodo.candidatos.toStringAsFixed(1)} cand/corte',
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          const Text(
            'Ningún método supera de forma sostenida el 1 % de acertar un fijo '
            'al azar. La app los muestra porque ayudan a ordenar el análisis, '
            'no porque adivinen el resultado.',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.4,
              color: Color(0xFFB45309),
            ),
          ),
        ],
      ),
    );
  }

  Widget _barraEstrategia(EstrategiaMedida estrategia) {
    final maximo = 35.0;
    final ancho = (estrategia.acierto / maximo).clamp(0.0, 1.0);
    final color = estrategia.ventaja >= 2
        ? const Color(0xFF16A34A)
        : estrategia.ventaja >= 0.8
            ? const Color(0xFF0EA5E9)
            : const Color(0xFF94A3B8);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  estrategia.nombre,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${estrategia.acierto.toStringAsFixed(1)} % '
                '(azar ${estrategia.azar.toStringAsFixed(0)} %)',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ancho,
              minHeight: 6,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${estrategia.descripcion} · ${leerVentaja(estrategia.ventaja)}',
            style: const TextStyle(fontSize: 9.5, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _acerca() {
    return _tarjeta(
      titulo: 'Acerca de',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/icon/icono_app.png',
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'VTablasPPL',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Desarrollado por $kDesarrollador',
                      style: TextStyle(fontSize: 11.5),
                    ),
                    Text(
                      'Versión $kVersionApp',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Los datos se descargan de las páginas públicas de resultados. '
            'La app no está afiliada a ninguna lotería estatal y no vende '
            'juegos de azar.',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.4,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _patrones() {
    return _tarjeta(
      titulo: 'Buscar un patrón dibujado',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'En la tabla, toca casillas para dibujar una figura y mantén '
            'apretada una casilla para marcarla como objetivo. La búsqueda '
            'recorre el historial y muestra dónde volvió a aparecer esa misma '
            'figura, de lo más nuevo a lo más viejo.',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
          const SizedBox(height: 8),
          const Text(
            'Los filtros aflojan la comparación: rotativo (los fijos pueden '
            'caer en otra casilla), decena, terminal, parejas, sin turno '
            '(todos los turnos de la lotería), global (las tres loterías), '
            'misma semana y mismo día del mes.',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
          const SizedBox(height: 8),
          const Text(
            'Mantener aspecto conserva la forma visual del dibujo dentro de la '
            'rejilla. La rejilla es la ventana: cada fila es una semana de '
            'siete días y la figura entera tiene que caber en ella, igual que '
            'se dibujó. Si el ancla cae en un día que deja una casilla del otro '
            'lado del borde, esa casilla salta de fila y la figura se deforma; '
            'esas apariciones no cuentan. Con sin turno o global la figura se '
            'corre entera de columna, nunca se aplasta en una sola: una L '
            'dibujada en Mañana y Tarde sigue siendo una L. La casilla '
            'objetivo entra en la figura.',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
          const SizedBox(height: 8),
          const Text(
            'El entorno se toma como en el busca minas: las casillas vecinas '
            'de cada casilla del dibujo (las de al lado y las de las esquinas), '
            'con el borde de la semana como límite y sin repetir las que tocan '
            'a dos casillas. En la rejilla por turnos esos números se pintan '
            'en azul fuerte y son los que cuenta la tarjeta «Entorno del '
            'dibujo».',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
          const SizedBox(height: 8),
          const Text(
            'En Cubabingo la rejilla es otra: las filas son días del mes y las '
            'columnas son cada mes con sus turnos. Ahí la forma se mide sobre '
            'esa rejilla —una casilla dos filas abajo y una columna a la '
            'derecha—, no por días de calendario, y por eso no se ofrece '
            '«mantener aspecto»: la figura es la regla. Los resultados se '
            'muestran recortados a la zona del dibujo con dos casillas de '
            'margen.',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
          const SizedBox(height: 8),
          const Text(
            'Florida empezó con un solo turno y después sumó el otro, y lo '
            'mismo pasó en las otras loterías. Cuando la casilla objetivo caía '
            'en un turno que todavía no existía, la aparición no cuenta: no es '
            'un vacío, es una casilla que no estaba.',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _colores() {
    return _tarjeta(
      titulo: 'Colores de la tabla',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const <Widget>[
          Text(
            'Las reglas de color pintan los fijos de toda la tabla. Se abren '
            'con el botón de la paleta, arriba en la tabla; la ventana es una '
            'hoja que se arrastra, igual que las notificaciones, y se refresca '
            'sola al agregar o quitar una regla.',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Fuera del modo patrón, mantén apretada una casilla de la tabla y '
            'sale un menú de colores en círculos: el que toques pinta esa '
            'casilla por encima de cualquier regla. El color manual se guarda '
            'con la casilla y se quita desde el mismo menú («Quitar el color de '
            'esta casilla»).',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Con el modo patrón encendido, mantener apretada una casilla la '
            'marca como objetivo en vez de abrir el menú de color.',
            style: TextStyle(fontSize: 11.5, height: 1.4, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _asesor() {
    const fuentes = <String>[
      'Convergencia de los cinco métodos',
      'Puntaje FFG y fijos críticos',
      'Frecuencia, atraso y racha corta del turno',
      'Decena y terminal dominantes',
      'Cuadrante dominante y cuadrante medido',
      'Color dominante de las reglas',
      'Posición atrasada (la decena y la terminal que más tardan)',
      'Dobles: los individuales atrasados y el empuje cuando el conjunto '
          'está cargado',
      'Dígitos por posición en cuatro ventanas: 3 meses, año actual, 3 a 5 '
          'años y todo el historial',
      'El mismo mes y la misma semana (domingo a domingo) de los años '
          'anteriores',
      'Los fijos que salieron después del último, con la palabra de la '
          'charada por número',
    ];

    return _tarjeta(
      titulo: 'El asesor',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Estudia la serie del turno con todo lo que ya calcula la app y le '
            'suma el estudio de siempre del bolitero. Después cuenta cuántas '
            'fuentes coinciden en cada fijo y ordena por consenso.',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
          const SizedBox(height: 8),
          for (final fuente in fuentes)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                '· $fuente',
                style: const TextStyle(fontSize: 11.5, height: 1.35),
              ),
            ),
          const SizedBox(height: 8),
          const Text(
            'Todo se calcula con la base del momento: cuando la app actualiza '
            'datos, el estudio se rehace. No hay números guardados de antes.',
            style: TextStyle(fontSize: 11.5, height: 1.4),
          ),
          const SizedBox(height: 8),
          const Text(
            'La charada se usa como se usa en la calle, pero con datos '
            'reales: «después del 44 CUACARA CON CUACARA salió el 46 HUMO '
            'BLANCO tres veces» es una transición contada sobre el historial. '
            'La palabra de cada número sale de la charada por número; al lado '
            'de cada número hay un botón para ver sus otras palabras. La '
            'cadena de palabras de los extras no se usa.',
            style: TextStyle(fontSize: 11.5, height: 1.4),
          ),
          const SizedBox(height: 8),
          const Text(
            'Que muchas fuentes coincidan hace la jugada explicable y '
            'reproducible, no más probable: la probabilidad de cada fijo sigue '
            'siendo 1 de 100 y el pago de la banca no cambia.',
            style: TextStyle(fontSize: 11.5, height: 1.4, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _notificaciones() {
    final total = state?.alertas.length ?? 0;

    return _tarjeta(
      titulo: 'Notificaciones',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            total == 0
                ? 'No hay alertas en el panel. Las predicciones de Prdcn no se '
                    'tocan desde acá.'
                : 'Tienes $total alertas en el panel. Al abrir la campana se '
                    'marcan como leídas. Limpiar el panel solo las quita de la '
                    'campana: Prdcn queda igual.',
            style: const TextStyle(fontSize: 11.5, height: 1.4),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: state == null || total == 0
                  ? null
                  : () async {
                      await state!.limpiarPanelAlertas();
                      await state!.marcarAlertasLeidas();
                    },
              icon: const Icon(Icons.delete_sweep_outlined, size: 18),
              label: const Text('Limpiar panel de notificaciones'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legal() {
    return _tarjeta(
      titulo: 'Aviso legal',
      hijo: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'VTablasPPL es una herramienta de consulta y análisis estadístico '
            'sin ánimo de lucro. No está afiliada, patrocinada ni avalada por '
            'las loterías estatales, sus operadores ni sus proveedores de datos.',
            style: TextStyle(fontSize: 11, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'La app no vende boletos, no procesa apuestas y no garantiza '
            'premios. Cada sorteo es independiente de los anteriores: los '
            'porcentajes y predicciones son referencias históricas, no promesas '
            'de resultado. Cualquier decisión de juego es responsabilidad '
            'exclusiva del usuario.',
            style: TextStyle(fontSize: 11, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'Los datos se muestran tal cual llegan de las fuentes públicas y '
            'pueden contener errores, retrasos o interrupciones. Verifica '
            'siempre los resultados en el canal oficial antes de reclamar un '
            'premio.',
            style: TextStyle(fontSize: 11, height: 1.45),
          ),
          SizedBox(height: 8),
          Text(
            'El juego puede causar adicción. Si decides jugar, hazlo con '
            'moderación y solo si eres mayor de 18 años. Prohibida su '
            'distribución a menores.',
            style: TextStyle(
              fontSize: 11,
              height: 1.45,
              fontWeight: FontWeight.w600,
              color: Color(0xFFB45309),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjeta({required String titulo, required Widget hijo}) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              titulo,
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            hijo,
          ],
        ),
      ),
    );
  }
}

class _Punto extends StatelessWidget {
  const _Punto({required this.titulo, required this.texto});

  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Icon(Icons.circle, size: 6, color: Color(0xFF0EA5E9)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  texto,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.4,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
