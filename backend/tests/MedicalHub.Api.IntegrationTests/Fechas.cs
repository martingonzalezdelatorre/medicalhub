namespace MedicalHub.Api.IntegrationTests;

/// <summary>
/// Fechas de prueba que no caducan. Las pruebas están escritas sobre un calendario de referencia (la semana del lunes 2-nov-2026),
/// pero la API rechaza, por ejemplo, ausencias que ya han empezado. <see cref="S"/> traslada cualquier fecha de ese calendario
/// un número entero de semanas hacia el futuro: conserva el día de la semana y las distancias entre fechas, y evita que la
/// semana de referencia contenga un cambio de hora (así los minutos de los turnos nocturnos no dependen de cuándo se ejecuta la prueba).
/// </summary>
public static class Fechas
{
    private static readonly DateOnly ReferenciaLunes = new(2026, 11, 2);

    /// <summary>Días (múltiplo de 7) que se trasladan las fechas de referencia.</summary>
    public static int Desplazamiento { get; } = CalcularDesplazamiento();

    /// <summary>Traslada una fecha «yyyy-MM-dd» del calendario de referencia.</summary>
    public static string S(string iso) => DateOnly.ParseExact(iso, "yyyy-MM-dd").AddDays(Desplazamiento).ToString("yyyy-MM-dd");

    private static int CalcularDesplazamiento()
    {
        var hoy = DateOnly.FromDateTime(DateTime.UtcNow);
        // Primer lunes con margen suficiente sobre «hoy» (la API admite ausencias desde ayer) y sin cambio de hora en su semana.
        var lunes = hoy.AddDays(3);
        while (lunes.DayOfWeek != DayOfWeek.Monday) lunes = lunes.AddDays(1);
        var zona = TimeZoneInfo.FindSystemTimeZoneById("Europe/Madrid");
        while (CambiaLaHora(lunes, zona)) lunes = lunes.AddDays(7);
        return Math.Max(0, lunes.DayNumber - ReferenciaLunes.DayNumber);
    }

    private static bool CambiaLaHora(DateOnly lunes, TimeZoneInfo zona)
    {
        // Desde el domingo anterior (los turnos de noche arrancan la víspera) hasta el lunes siguiente.
        var offsets = Enumerable.Range(-1, 10)
            .Select(d => zona.GetUtcOffset(lunes.AddDays(d).ToDateTime(new TimeOnly(12, 0), DateTimeKind.Unspecified)))
            .Distinct();
        return offsets.Count() > 1;
    }
}
