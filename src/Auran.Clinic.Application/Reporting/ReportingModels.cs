namespace Auran.Clinic.Application.Reporting;

public enum DashboardTrendPeriod
{
    Week,
    Month,
    Year
}

public sealed record DashboardSummaryResponse(
    DateOnly LocalDate,
    int TotalPatients,
    int VisitsToday,
    int ActiveQueue,
    int CompletedVisitsToday,
    int CompletedVisitsStartedToday,
    int PendingDocumentation,
    int FollowUpsToday,
    int OverdueFollowUps,
    IReadOnlyList<DashboardDailyVisitsResponse> WeeklyVisits,
    IReadOnlyList<DashboardDailyVisitsResponse> TrendVisits,
    IReadOnlyList<DashboardDailyVisitsResponse> TrendCompletedDocumentation,
    DateOnly TrendFromDate,
    DateOnly TrendToDate,
    bool TrendIsMonthly);

public sealed record DashboardDailyVisitsResponse(DateOnly LocalDate, int Count);

public sealed record ReportBrandingResponse(string ClinicName, string? LogoUrl, string? TimeZoneId);

public sealed class VisitReportQuery
{
    public DateOnly? FromDate { get; init; }
    public DateOnly? ToDate { get; init; }
    public Guid? DoctorId { get; init; }
    public string? VisitStatus { get; init; }
    public string? DocumentationStatus { get; init; }
}

public sealed record VisitReportRowResponse(
    Guid VisitId,
    Guid PatientId,
    string PatientNumber,
    string PatientName,
    Guid DoctorId,
    string DoctorName,
    string VisitStatus,
    string DocumentationStatus,
    DateTime EntryAtUtc,
    DateTime? CompletedAtUtc,
    DateTime? ExitAtUtc,
    string? Diagnosis,
    string? TreatmentPlan);

public sealed record VisitReportResponse(
    DateOnly? FromDate,
    DateOnly? ToDate,
    int TotalCount,
    IReadOnlyList<VisitReportRowResponse> Rows);

public sealed record ReportExportResponse(
    byte[] Content,
    string ContentType,
    string FileName);
