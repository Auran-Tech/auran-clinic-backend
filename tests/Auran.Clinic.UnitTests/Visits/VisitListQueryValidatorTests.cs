using Auran.Clinic.Application.Visits;

namespace Auran.Clinic.UnitTests.Visits;

public sealed class VisitListQueryValidatorTests
{
    [Fact]
    public void Pending_documentation_filter_cannot_conflict_with_a_single_status()
    {
        var validator = new VisitListQueryValidator();

        Assert.True(validator.Validate(new VisitListQuery
        {
            PendingDocumentationOnly = true
        }).IsValid);
        Assert.False(validator.Validate(new VisitListQuery
        {
            PendingDocumentationOnly = true,
            DocumentationStatus = Auran.Clinic.Domain.Enums.DocumentationStatus.Pending
        }).IsValid);
    }

    [Fact]
    public void Rejects_invalid_pagination_sort_and_date_range()
    {
        var validator = new VisitListQueryValidator();

        var result = validator.Validate(new VisitListQuery
        {
            Page = 0,
            PageSize = 100,
            SortBy = "clinicalNotes",
            FromDate = new DateOnly(2026, 10, 29),
            ToDate = new DateOnly(2026, 10, 28)
        });

        Assert.False(result.IsValid);
        Assert.Contains(result.Errors, error => error.PropertyName == "Page");
        Assert.Contains(result.Errors, error => error.PropertyName == "PageSize");
        Assert.Contains(result.Errors, error => error.PropertyName == "SortBy");
        Assert.Contains(result.Errors, error => error.ErrorMessage.Contains("FromDate"));
    }

    [Fact]
    public void Accepts_bounded_visit_filters()
    {
        var validator = new VisitListQueryValidator();

        var result = validator.Validate(new VisitListQuery
        {
            Page = 2,
            PageSize = 20,
            Search = "Patient",
            SortBy = "patientName"
        });

        Assert.True(result.IsValid);
    }

    [Fact]
    public void Rejects_last_calendar_date_before_exclusive_end_overflows()
    {
        var validator = new VisitListQueryValidator();

        var result = validator.Validate(new VisitListQuery
        {
            ToDate = DateOnly.MaxValue
        });

        Assert.False(result.IsValid);
        Assert.Contains(result.Errors, error => error.PropertyName == "ToDate");
    }
}
