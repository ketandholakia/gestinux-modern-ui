/* 
      Liste des journaux non clôturés avant la fin de période
      Compte tenu des spécifications FEC, il faut que cette requête ne retourne rien
 */
SELECT CONCAT('Journal non cloturé : ',J.Code) as 'Anomalie'
FROM Journals J 
WHERE J.CloseDate is NULL OR J.CloseDate < :EndDate
