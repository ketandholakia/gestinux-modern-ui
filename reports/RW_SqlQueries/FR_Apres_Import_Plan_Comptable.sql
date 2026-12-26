/*********************************************************************************************
Ce script est utile après import d'un plan comptable français 
qui définit en fonction de leur racine et de manière fixe les comptes de bilan et lettrables
*********************************************************************************************/

/* Met en compte de bilan les comptes de classe 1 à 5 et 8
   Permettant un report à nouveau lors d'une clôture d'exercice */
UPDATE Accounts Set ANouveau=1 WHERE not (Account Like '6%' or Account Like '7%');

/* Rend lettrables tous les comptes de tiers (classe 4) */
UPDATE Accounts Set Reconciliation=1 WHERE Account Like '4%'; 




