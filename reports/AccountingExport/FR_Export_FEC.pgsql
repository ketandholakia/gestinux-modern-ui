    SELECT
       j.Code AS JournalCode,
       j.Name AS JournalLib,
       row_number() OVER (ORDER BY m.Id) as EcritureNum,
       to_char(m.EntryDate, 'YYYYmmdd') AS EcritureDate,
       a.Account AS CompteNum,
       a.Name AS CompteLib,
       m.Id AS PieceRef,
       to_char(m.MoveDate, 'YYYYmmdd') AS PieceDate,
       m.MoveText AS EcritureLib,
       CASE WHEN ml.Amount > 0 THEN ml.Amount ELSE NULL END AS Debit,
       CASE WHEN ml.Amount < 0 THEN -ml.Amount ELSE NULL END AS Credit,
       r.ReconciliationString AS EcritureLet,
       to_char(r.EntryDate, 'YYYYmmdd HH24:MM:SS') AS DateLet,
       to_char(m.UpdateDate, 'YYYYmmdd HH24:MM:SS') AS ValidDate
    FROM Moves m
    JOIN journals j ON j.Id=m.JournalId
    JOIN Movelines ml ON ml.MoveNumber=m.Id
    JOIN Accounts a ON a.id=ml.AccountId
    LEFT JOIN Reconciliations r ON r.MoveLineId=ml.MoveLineId
    WHERE m.MoveDate BETWEEN :StartDate AND :EndDate ;
