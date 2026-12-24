import Foundation

private typealias N = ScoreNumbers

extension ScoreStrings {
    static let es = ScoreStrings(
        name: "Preparación para el fútbol",
        outOf100: { "\($0)/100" },
        usualDay: { "Día habitual: \($0)" },
        withLevel: { "\($0) · \($1)" },
        accessibility: { "Preparación para el fútbol \($0) de 100, \($1), según \($2) de \($3) señales." },

        todayAbove: { "Hoy \($0), por encima de tu día habitual (\($1))." },
        todayNear: { "Hoy \($0), cerca de tu día habitual (\($1))." },
        todayBelow: { "Hoy \($0), por debajo de tu día habitual (\($1))." },
        off: { "Hoy \($1): \($0) fuera de lo habitual, por eso por debajo de \($2)." },
        expectedAfterMatch: { "Lo habitual en ti tras un partido: \($0) \($1)." },
        adding: { "Suman: \($0)." },
        taking: { "Restan: \($0)." },
        allNearUsual: "Todas las señales están cerca de tus valores habituales.",
        restNearUsual: "Las demás señales están cerca de tus valores habituales.",
        provisional: "Provisional: falta el cuestionario de hoy y aún puede cambiar mucho el número.",
        learning: { "El número aparece cuando al menos \($0) señales tengan resultado (ahora \($1) de \($2))." },
        affectedInside: { "Marcado como afectado hoy, así que solo mueve el número dentro de su color: \($0)." },
        ill: "No te encuentras bien: hoy sin número. Descansa.",
        changeUp: { "\($0) más que ayer. Mayor cambio: \($1)." },
        changeDown: { "\($0) menos que ayer. Mayor cambio: \($1)." },

        barsTitle: { "Puntos respecto a tu día habitual (\($0))" },
        notCounted: "no cuenta",
        offTag: "fuera de lo habitual",
        afterMatchTag: "habitual tras un partido",
        illName: "enfermo",

        trendNote: "Las mismas señales que los gráficos de abajo, en un solo número.",
        trendCaption: { "Días con número: \($0). Verde \($1), naranja \($2), rojo \($3)." },
        trendEmpty: "Aún no hay días con número. Aparece cuando suficientes señales tienen resultado.",
        trendLines: { "Líneas discontinuas en \($0) y \($1): donde cambia el color." },
        legendNumber: "Número",
        legendProvisional: "Sin cuestionario",

        metrics: { [spanish] }
    )

    static var spanish: MetricExplanation {
        MetricExplanation(
            id: "readinessScore",
            title: "Preparación para el fútbol (0–100)",
            summary: "Las cuatro señales del semáforo en un número: \(N.usual) es tu día habitual.",
            what: "Un número de 0 a 100 a partir de tu cuestionario de la mañana, el sueño de anoche, tu frecuencia cardiaca en reposo y, con banda pectoral, tu VFC de la mañana. Cada señal suma o resta puntos frente a tus propios valores habituales, y la tarjeta los muestra: \(N.usual) más esos puntos es el número. No es un porcentaje de recuperación ni la Readiness de Apple (0–10).",
            why: "Un número se lee rápido, pero puede ocultar qué señal está fuera de lo habitual. Por eso los puntos de cada señal se ven siempre y el número mantiene exactamente los colores del semáforo.",
            howItWorks: "Cada señal se coloca en la banda que ves en los gráficos de Recuperación: 0 es tu valor habitual, −1 la línea por debajo de la cual la señal está fuera de lo habitual, +1 el borde superior de la banda. Por encima ya no suma más. El cuestionario cuenta 1/3, el sueño 1/3 y el corazón 1/3 (FC en reposo y VFC 1/6 cada una; sin banda, la FC en reposo lleva todo el tercio). Una señal sin resultado se deja fuera y las demás se reparten su peso. El número es \(N.usual) + \(N.spread) × la media ponderada − \(N.penalty) por cada señal fuera de lo habitual (como mucho dos). Así un día verde siempre está entre \(N.low(.green)) y \(N.high(.green)), uno naranja entre \(N.low(.orange)) y \(N.high(.orange)) y uno rojo entre \(N.low(.red)) y \(N.high(.red)): el número nunca dice otra cosa que el color. El día después de un partido, el cuestionario se compara con tu día habitual, así que el número muestra que estás menos fresco aunque el color siga verde. El número aparece cuando al menos \(N.minimum) señales tienen resultado; sin el cuestionario de hoy es provisional; un día en que te marcas como enfermo no hay número. La sugerencia de hoy y tus planes siguen el color, no el número.",
            whatToDo: "Mira primero el color y luego los puntos: muestran qué señal se movió. Los cambios de menos de unos \(N.change) puntos de un día a otro son sobre todo ruido, así que la app solo comenta los mayores. \(N.usual) es tu día normal y 100 uno excepcional, no una meta.",
            limits: "Describe tu recuperación frente a tu propia normalidad. No está validado, no predice rendimiento, lesiones ni enfermedades y no se puede comparar con otros jugadores ni con las puntuaciones de preparación de Oura, WHOOP, Garmin o Apple. Se queda en tus dispositivos y nunca se comparte.",
            evidence: "Ninguna puntuación compuesta de preparación ha sido validada y los fabricantes no publican sus fórmulas. Las partes siguen la investigación: el cuestionario es la señal más sensible, y los ensayos guiados por VFC frenaron el entrenamiento intenso cuando una señal estaba fuera de lo habitual en lugar de diluirla en una media. Los números \(N.usual), \(N.spread) y \(N.penalty), los pesos y el mínimo son decisiones propias de la app."
        )
    }
}
