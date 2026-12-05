SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @clinicEmail nvarchar(256) = N'$(ClinicEmail)';
DECLARE @localDate date = TRY_CONVERT(date, '$(LocalDate)', 23);
DECLARE @clinicId uniqueidentifier;

IF @localDate IS NULL
    THROW 51000, 'A valid clinic-local date is required.', 1;

SELECT @clinicId = clinic.Id
FROM Clinics AS clinic
JOIN Users AS adminUser ON adminUser.ClinicId = clinic.Id
WHERE adminUser.Email = @clinicEmail
  AND adminUser.IsSuperUser = 1
  AND clinic.TimeZoneId = 'Africa/Cairo';

IF @clinicId IS NULL
    THROW 51001, 'A Cairo-timezone local demo clinic administrator was not found.', 1;

DECLARE @dailyCounts TABLE (DayOffset int PRIMARY KEY, VisitCount int);
INSERT INTO @dailyCounts (DayOffset, VisitCount)
VALUES (6, 4), (5, 6), (4, 5), (3, 7), (2, 6), (1, 8);

DECLARE @dayOffset int = 6;
DECLARE @created int = 0;
DECLARE @updated int = 0;

BEGIN TRANSACTION;

WHILE @dayOffset >= 1
BEGIN
    DECLARE @visitCount int = (
        SELECT VisitCount FROM @dailyCounts WHERE DayOffset = @dayOffset
    );
    DECLARE @item int = 1;

    WHILE @item <= @visitCount
    BEGIN
        DECLARE @patientNumber int = 13 + ((@dayOffset + @item - 1) % 8);
        DECLARE @patientName nvarchar(256) = CONCAT(
            'Demo Patient ', RIGHT(CONCAT('0', @patientNumber), 2), ' - History'
        );
        DECLARE @doctorEmail nvarchar(256) = CONCAT(
            'demo.doctor.0', 1 + ((@item - 1) % 3), '@example.invalid'
        );
        DECLARE @patientId uniqueidentifier;
        DECLARE @doctorId uniqueidentifier;

        SELECT @patientId = Id
        FROM Patients
        WHERE ClinicId = @clinicId AND FullName = @patientName;

        SELECT @doctorId = Id
        FROM Users
        WHERE ClinicId = @clinicId AND Email = @doctorEmail;

        IF @patientId IS NULL OR @doctorId IS NULL
            THROW 51002, 'Run the API demo seed before adding dashboard history.', 1;

        DECLARE @visitId uniqueidentifier = CONVERT(
            uniqueidentifier,
            HASHBYTES(
                'MD5',
                CONCAT(CONVERT(varchar(36), @clinicId), '|dashboard|', @dayOffset, '|', @item)
            )
        );
        DECLARE @entryAtUtc datetime2 = DATEADD(
            minute,
            @item * 15,
            DATEADD(hour, 9, CONVERT(datetime2, DATEADD(day, -@dayOffset, @localDate)))
        );
        DECLARE @completedAtUtc datetime2 = DATEADD(minute, 40, @entryAtUtc);

        IF EXISTS (SELECT 1 FROM Visits WHERE Id = @visitId AND ClinicId <> @clinicId)
            THROW 51003, 'A demo visit identifier collided with another clinic.', 1;

        IF EXISTS (SELECT 1 FROM Visits WHERE Id = @visitId)
        BEGIN
            UPDATE Visits
            SET PatientId = @patientId,
                DoctorId = @doctorId,
                Status = 'Completed',
                DocumentationStatus = 'Completed',
                EntryAtUtc = @entryAtUtc,
                CompletedAtUtc = @completedAtUtc,
                ExitAtUtc = @completedAtUtc,
                UpdatedDate = SYSUTCDATETIME()
            WHERE Id = @visitId AND ClinicId = @clinicId;
            SET @updated += 1;
        END
        ELSE
        BEGIN
            INSERT INTO Visits (
                Id,
                PatientId,
                DoctorId,
                Status,
                DocumentationStatus,
                EntryAtUtc,
                CompletedAtUtc,
                ExitAtUtc,
                CreatedDate,
                ClinicId
            )
            VALUES (
                @visitId,
                @patientId,
                @doctorId,
                'Completed',
                'Completed',
                @entryAtUtc,
                @completedAtUtc,
                @completedAtUtc,
                @entryAtUtc,
                @clinicId
            );
            SET @created += 1;
        END;

        SET @item += 1;
    END;

    SET @dayOffset -= 1;
END;

-- Add two completed visits in each of the previous eleven clinic-local months.
-- These IDs belong only to this synthetic fixture and existing rows are preserved.
DECLARE @monthOffset int = 1;
WHILE @monthOffset <= 11
BEGIN
    DECLARE @monthDate date = DATEFROMPARTS(
        YEAR(DATEADD(month, -@monthOffset, @localDate)),
        MONTH(DATEADD(month, -@monthOffset, @localDate)),
        15
    );
    DECLARE @monthlyItem int = 1;

    WHILE @monthlyItem <= 2
    BEGIN
        DECLARE @monthlyPatientId uniqueidentifier;
        DECLARE @monthlyDoctorId uniqueidentifier;
        DECLARE @monthlyPatientName nvarchar(256) = CONCAT(
            'Demo Patient ', 12 + @monthlyItem, ' - History'
        );
        DECLARE @monthlyDoctorEmail nvarchar(256) = CONCAT(
            'demo.doctor.0', @monthlyItem, '@example.invalid'
        );

        SELECT @monthlyPatientId = Id FROM Patients
        WHERE ClinicId = @clinicId AND FullName = @monthlyPatientName;
        SELECT @monthlyDoctorId = Id FROM Users
        WHERE ClinicId = @clinicId AND Email = @monthlyDoctorEmail;

        IF @monthlyPatientId IS NULL OR @monthlyDoctorId IS NULL
            THROW 51004, 'Run the API demo seed before adding monthly dashboard history.', 1;

        DECLARE @monthlyVisitId uniqueidentifier = CONVERT(
            uniqueidentifier,
            HASHBYTES(
                'MD5',
                CONCAT(CONVERT(varchar(36), @clinicId), '|dashboard-month|', @monthOffset, '|', @monthlyItem)
            )
        );
        DECLARE @monthlyEntryUtc datetime2 = DATEADD(
            minute,
            @monthlyItem * 15,
            DATEADD(hour, 9, CONVERT(datetime2, @monthDate))
        );
        DECLARE @monthlyCompletedUtc datetime2 = DATEADD(minute, 40, @monthlyEntryUtc);

        IF EXISTS (SELECT 1 FROM Visits WHERE Id = @monthlyVisitId AND ClinicId <> @clinicId)
            THROW 51005, 'A monthly demo visit identifier collided with another clinic.', 1;

        IF NOT EXISTS (SELECT 1 FROM Visits WHERE Id = @monthlyVisitId)
        BEGIN
            INSERT INTO Visits (
                Id, PatientId, DoctorId, Status, DocumentationStatus,
                EntryAtUtc, CompletedAtUtc, ExitAtUtc, CreatedDate, ClinicId
            )
            VALUES (
                @monthlyVisitId, @monthlyPatientId, @monthlyDoctorId,
                'Completed', 'Completed', @monthlyEntryUtc,
                @monthlyCompletedUtc, @monthlyCompletedUtc, @monthlyEntryUtc, @clinicId
            );
            SET @created += 1;
        END;

        SET @monthlyItem += 1;
    END;

    SET @monthOffset += 1;
END;

-- Refresh only open synthetic demo visits in this confirmed local demo clinic.
-- Keep the visit and queue arrival times equal so dashboard and Live Queue agree.
DECLARE @nowUtc datetime2 = SYSUTCDATETIME();
DECLARE @clinicDayStartUtc datetime2 = CAST(
    (CAST(@localDate AS datetime2) AT TIME ZONE 'Egypt Standard Time' AT TIME ZONE 'UTC')
    AS datetime2
);
DECLARE @minutesIntoDay int = DATEDIFF(minute, @clinicDayStartUtc, @nowUtc);
DECLARE @demoQueueTimes TABLE (QueueId uniqueidentifier PRIMARY KEY, VisitId uniqueidentifier, EntryAtUtc datetime2);

INSERT INTO @demoQueueTimes (QueueId, VisitId, EntryAtUtc)
SELECT queue.Id,
       queue.VisitId,
       DATEADD(minute,
           -CASE
               WHEN @minutesIntoDay <= 5 THEN 0
               WHEN 5 + ((ROW_NUMBER() OVER (ORDER BY queue.Id) - 1) % 9) * 5 >= @minutesIntoDay
                   THEN @minutesIntoDay - 1
               ELSE 5 + ((ROW_NUMBER() OVER (ORDER BY queue.Id) - 1) % 9) * 5
           END,
           @nowUtc)
FROM QueueEntries AS queue
JOIN Patients AS patient ON patient.Id = queue.PatientId AND patient.ClinicId = @clinicId
JOIN Users AS doctor ON doctor.Id = queue.DoctorId AND doctor.ClinicId = @clinicId
JOIN Visits AS visit ON visit.Id = queue.VisitId AND visit.ClinicId = @clinicId
WHERE queue.ClinicId = @clinicId
  AND queue.ExitAtUtc IS NULL
  AND queue.EntryAtUtc = queue.CreatedDate
  AND visit.Status = 'Open'
  AND visit.EntryAtUtc >= @clinicDayStartUtc
  AND patient.FullName LIKE N'Demo%'
  AND doctor.Email LIKE 'demo.doctor.%@example.invalid';

UPDATE history
SET ChangedAtUtc = DATEADD(
    second,
    DATEDIFF(second, queue.EntryAtUtc, planned.EntryAtUtc),
    history.ChangedAtUtc
)
FROM QueueStatusHistory AS history
JOIN QueueEntries AS queue ON queue.Id = history.QueueEntryId AND queue.ClinicId = @clinicId
JOIN @demoQueueTimes AS planned ON planned.QueueId = queue.Id
WHERE history.ClinicId = @clinicId;

UPDATE queue
SET EntryAtUtc = planned.EntryAtUtc
FROM QueueEntries AS queue
JOIN @demoQueueTimes AS planned ON planned.QueueId = queue.Id;

UPDATE visit
SET EntryAtUtc = planned.EntryAtUtc
FROM Visits AS visit
JOIN @demoQueueTimes AS planned ON planned.VisitId = visit.Id;

COMMIT TRANSACTION;

SELECT @created AS CreatedHistoricalVisits,
       @updated AS RefreshedHistoricalVisits,
       (SELECT COUNT(*) FROM @demoQueueTimes) AS RefreshedDemoQueueWaits;
GO
