//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//

unit UnitDataModule;

// don't use any UI dependent unit (Forms, Dialogs...)

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  DB,
  LResources,
  GCommon,
  GDbconnection,
  GTable;

const
  // Reorg prompt when current version is below this version
  // To be increased after every database alter (new table, new or changed field, constraint or index)
  // Cannot be greater than Version (Read from Version.inc)
  Database_version_expected = '1.6-alpha-1';
  // MinDbVersion to be stored in database : prevent a lower version to use the database
  MinDbVersionRequired = '1.5-rc-5';

type
  { TDataModule1 }
  TDataModule1 = class(TDataModule)
    ableBanksId2: TAutoIncField;
    Db: TGDbConnection;
    TableCompany: TGTable;
    TableCompanyCountryId: TLongintField;
    TableCompanyCountryName: TStringField;
    TableCompanyaddress1: Tstringfield;
    TableCompanyaddress2: Tstringfield;
    TableCompanycity: Tstringfield;
    TableCompanyCreditNoteEncoding: TStringField;
    TableCompanyDefaultCurrency: TStringField;
    TableCompanyDeliveryBillEncoding: TStringField;
    TableCompanyEdiChrono: TLongintField;
    TableCompanyEdiCompanyCode: TStringField;
    TableCompanyEdiSellerCode: TStringField;
    TableCompanyEmail: Tstringfield;
    TableCompanyfiscalidentification1: Tstringfield;
    TableCompanyfiscalidentification2: Tstringfield;
    TableCompanyfullcompanyname: Tstringfield;
    TableCompanyId: TAutoIncField;
    TableCompanyNextCreditNoteNumber: TLongintField;
    TableCompanyNextDeliveryBillNumber: TLongintField;
    TableCompanyNextOrderNumber: TLongintField;
    TableCompanyNextQuoteNumber: TLongintField;
    TableCompanyOrderEncoding: TStringField;
    TableCompanyphone: Tstringfield;
    TableCompanypostcode: Tstringfield;
    TableCompanyAddress: TStringField;
    TableCompanyAddressCityPostcode: TStringField;
    TableCompanyAddressPostCodeCity: TStringField;
    TableCompanyFullAddress: TStringField;
    TableCompanyInvoiceEncoding: TStringField;
    TableCompanyLastDbVersion: TStringField;
    TableCompanyMinDbVersion: TStringField;
    TableCompanyNextInvoiceNumber: TLongintField;
    TableCompanyProductCodeLength: TSmallintField;
    TableCompanyQuoteEncoding: TStringField;
    TableCompanyReconciliationRegulCreditAccountId: TLongintField;
    TableCompanyReconciliationRegulDebitAccountId: TLongintField;
    TableCompanyReconciliationRegulJournalId: TLongintField;
    TableCompanyReconciliationRegulMax: TLongintField;
    TableCompanyStockEntryMode: TSmallintField;
    TableCompanyWarningMessage: TStringField;
    TableCompanyUpdatedate: Tdatetimefield;
    TableCompanyUpdateUser: TStringField;

    TableContacts: TGTable;
    TableContactsId: TAutoIncField;
    TableContactsEMail: TStringField;
    TableContactsFax: TStringField;
    TableContactsFirstName: TStringField;
    TableContactsMiddleName: TStringField;
    TableContactsLastName: TStringField;
    TableContactsContactFunction: TStringField;
    TableContactsMobilePhone: TStringField;
    TableContactsPhone: TStringField;
    TableContactsTitleId: TLongintField;
    TableContactsUpdateDate: TDateTimeField;
    TableContactsUpdateUser: TStringField;

    TableCustomerContacts: TGTable;
    TableCustomerContactsId: TAutoIncField;
    TablecustomerContactsCustomerid: Tlongintfield;
    TableCustomerContactsContactId: TLongintField;
    TableCustomerContactsUpdatedate: Tdatetimefield;
    TableCustomerContactsUpdateUser: TStringField;

    TableCustomerDuesId: TAutoIncField;
    TableCustomerDuesAmount: TLargeintField;
    TableCustomerDuesDueDate: TDateField;
    TableCustomerDuesInvoiceId: TLongintField;
    TableCustomerDuesUpdateDate: TDateTimeField;
    TableCustomerDuesUpdateUser: TStringField;

    TableCustomerDuesPayments: TGTable;
    TableCustomerDuesPaymentsId: TAutoIncField;
    TableCustomerDuesPaymentsDepositRef: TStringField;
    TableCustomerDuesPaymentsDueId: TLongintField;
    TableCustomerDuesPaymentsSalesDocDueId: TLongintField;
    TableCustomerDuesPaymentsMoveLineId: TLongintField;
    TableCustomerDuesPaymentsPaymentMode: TSmallintField;
    TableCustomerDuesPaymentsPaymentRef: TStringField;
    TableCustomerDuesPaymentsReference: TStringField;
    TableCustomerDuesPaymentsUpdateDate: TDateTimeField;
    TableCustomerDuesPaymentsUpdateUser: TStringField;

    TableFiscalYears: TGTable;
    TableFiscalYearsId: TAutoIncField;
    TableFiscalYearsANouveauMoveId: TLongintField;
    TableFiscalYearsJournalsCloseDate: TDateTimeField;
    TableFiscalYearsResultMoveId: TLongintField;
    TableFiscalYearsActive: TSmallintField;
    TableFiscalYearsEndDate: TDateField;
    TableFiscalYearsStartDate: TDateField;
    TableFiscalYearsNumberOfMonths: TLongintField;
    TableFiscalYearsUpdatedate: Tdatetimefield;
    TableFiscalYearsUpdateUser: TStringField;
    TableJournalsId1: TAutoIncField;

    TableJournalsLocks: TGTable;
    TableJournalsLocksConnectionId: TStringField;
    TableJournalsLocksEndDate: TDateTimeField;
    TableJournalsLocksJournalId: TLongintField;
    TableJournalsLocksStartDate: TDateTimeField;
    TableJournalsLocksUsername: TStringField;
    TableJournalsLocksUpdateDate: TDateTimeField;
    TableJournalsLocksUpdateUser: TStringField;
    TableJournalLocksUpdateUser: TStringField;
    TableMoveLinesId: TAutoIncField;
    TableMoveLinesMoveLineId: TLongintField;

    TableOrdersDuesAmount: TLargeintField;
    TableOrdersDuesDocId: TLongintField;
    TableOrdersDuesDueDate: TDateField;
    TableOrdersDuesId: TAutoIncField;
    TableOrdersDuesUpdateDate: TDateTimeField;
    TableOrdersDuesUpdateUser: TStringField;

    TableOrdersLines: TGTable;
    TableOrdersLinesDocLineId1: TLongintField;
    TableOrdersLinesId: TAutoIncField;
    TableOrdersLinesDeliveryClosed: TSmallintField;
    TableOrdersLinesDeliveryDate: TDateField;
    TableOrdersLinesDocLineId: TLongintField;
    TableOrdersLinesId1: TAutoIncField;
    TableOrdersLinesUpdateDate: TDateTimeField;
    TableOrdersLinesUpdateDate1: TDateTimeField;
    TableOrdersLinesUpdateUser: TStringField;
    TableOrdersLinesUpdateUser1: TStringField;

    TablePaymentModes: TGTable;
    TablePaymentModesId: TAutoIncField;
    TablePaymentModesName: TStringField;
    TablePaymentModesInvoiceText: TMemoField;
    TablePaymentModesUpdateDate: TDateTimeField;
    TablePaymentModesUpdateUser: TStringField;

    TablePaymentModesDues: TGTable;
    TablePaymentModesDuesId: TAutoIncField;
    TablePaymentModesDuesDelayInDays: TSmallintField;
    TablePaymentModesDuesPaymentDay: TSmallintField;
    TablePaymentModesDuesPaymentModeId: TLongintField;
    TablePaymentModesDuesPercent: TSmallintField;
    TablePaymentModesDuesUpdateDate: TDateTimeField;
    TablePaymentModesDuesUpdateUser: TStringField;
    TableProductGroupsCoeffStockSales: TLongintField;
    TableProductGroupsInternalNotes: TMemoField;
    TableProductGroupsPicture: TMemoField;
    TableProductGroupsPublicDescription: TMemoField;
    TableProductGroupsSalesUnitId: TLongintField;
    TableProductGroupsStockManaged: TSmallintField;
    TableProductGroupsStockUnitId: TLongintField;

    TableProductSalesAccounts: TGTable;
    TableProductSalesId: TAutoIncField;
    TableProductSalesAccountsUpdateDate: TDateTimeField;
    TableProductSalesAccountsUpdateUser: TStringField;
    TableProductSalesAccountsProductId: TLongintField;
    TableProductSalesAccountsSalesAccountId: TLongintField;
    TableProductSalesAccountsSalesCategoryId: TLongintField;

    TableProductGroups: TGTable;
    TableProductGroupsId: TAutoIncField;
    TableProductGroupsColor: TLongintField;
    TableProductGroupsName: TStringField;
    TableProductGroupsParentId: TLongintField;
    TableProductGroupsUpdateDate: TDateTimeField;
    TableProductGroupsUpdateUser: TStringField;

    TableProducts: TGTable;
    TableProductsCoeffStockSales: TLongintField;
    TableProductsId: TLongintField;
    TableProductsCode: TStringField;
    TableProductsGroupId: TLongintField;
    TableProductsInternalNotes: TMemoField;
    TableProductsName: TStringField;
    TableProductsPicture: TMemoField;
    TableProductsPublicDescription: TMemoField;
    TableProductsSalesUnitId: TLongintField;
    TableProductsStockManaged: TSmallintField;
    TableProductsStockUnitId: TLongintField;
    TableProductsUpdateDate: TDateTimeField;
    TableProductsUpdateUser: TStringField;

    TableProductTaxes: TGTable;
    TableProductTaxesId: TLongintField;
    TableProductTaxesGroupId: TLongintField;
    TableProductTaxesProductId: TLongintField;
    TableProductTaxesSalesCategoryId: TLongintField;
    TableProductTaxesTaxId: TLongintField;
    TableProductTaxesUpdateDate: TDateTimeField;
    TableProductTaxesUpdateUser: TStringField;

    TableProductTariffs: TGTable;
    TableProductTariffsId: TLongintField;
    TableProductTariffsPrice: TLongintField;
    TableProductTariffsProductId: TLongintField;
    TableProductTariffsTariffId: TLongintField;
    TableProductTariffsUpdateDate: TDateTimeField;
    TableProductTariffsUpdateUser: TStringField;
    TableSalesCategoriesId1: TAutoIncField;

    TableSalesDocs: TGTable;
    TableSalesDocsDeliveryCountryId: TLongintField;
    TableSalesDocsId: TAutoIncField;
    TableSalesDocsAreaId: TLongintField;
    TableSalesDocsCategoryId: TLongintField;
    TableSalesDocsCustomerAccountId: TLongintField;
    TableSalesDocsCustomerId: TLongintField;
    TableSalesDocsCustomerName: TStringField;
    TableSalesDocsDeliveryAddress1: TStringField;
    TableSalesDocsDeliveryAddress2: TStringField;
    TableSalesDocsDeliveryCity: TStringField;
    TableSalesDocsDeliveryContactName: TStringField;
    TableSalesDocsDeliveryPostCode: TStringField;
    TableSalesDocsDocCode: TStringField;
    TableSalesDocsDocDate: TDateField;
    TableSalesDocsDocNumber: TLongintField;
    TableSalesDocsDocType: TSmallintField;
    TableSalesDocsInvoiceAddress1: TStringField;
    TableSalesDocsInvoiceAddress2: TStringField;
    TableSalesDocsInvoiceCity: TStringField;
    TableSalesDocsInvoiceContactName: TStringField;
    TableSalesDocsInvoiceCountryId: TLongintField;
    TableSalesDocsInvoicePostCode: TStringField;
    TableSalesDocsLayoutId: TLongintField;
    TableSalesDocsPaymentModeId: TLongintField;
    TableSalesDocsTariffId: TLongintField;
    TableSalesDocsValidated: TSmallintField;
    TableSalesDocsDeliveryAddressId: TLongintField;
    TableSalesDocsDeliveryEdiCode: TStringField;
    TableSalesDocsEDIChrono: TLongintField;
    TableSalesDocsEDIDate: TDateTimeField;
    TableSalesDocsExternalReference: TStringField;
    TableSalesDocsInvoiceEdiCode: TStringField;
    TableSalesDocsUpdateDate: TDateTimeField;
    TableSalesDocsUpdateUser: TStringField;

    TableSalesDocsDues: TGTable;
    TableSalesDocsDuesId: TAutoIncField;
    TableSalesDocsDuesAmount: TLargeintField;
    TableSalesDocsDuesDocId: TLongintField;
    TableSalesDocsDuesDueDate: TDateField;
    TableSalesDocsDuesUpdateDate: TDateTimeField;
    TableSalesDocsDuesUpdateUser: TStringField;

    TableQueries: TGTable;
    TableQueriesDistribution: TSmallintField;
    TableQueriesId: TAutoIncField;
    TableQueriesName: TStringField;
    TableQueriesSqlCode: TMemoField;
    TableQueriesReportType: TStringField;
    TableQueriesUpdateDate: TDateTimeField;
    TableQueriesUpdateUser: TStringField;

    TableSalesDocsLines: TGTable;
    TableSalesDocsLinesId: TAutoIncField;
    TableSalesDocsLinesAccountId: TLongintField;
    TableSalesDocsLinesDescription: TStringField;
    TableSalesDocsLinesDescription2: TStringField;
    TableSalesDocsLinesDocId: TLongintField;
    TableSalesDocsLinesOrderNum: TSmallintField;
    TableSalesDocsLinesProductId: TLongintField;
    TableSalesDocsLinesQuantity: TLongintField;
    TableSalesDocsLinesRowType: TSmallintField;
    TableSalesDocsLinesUnitId: TLongintField;
    TableSalesDocsLinesUnitPrice: TLongintField;
    TableSalesDocsLinesWarehouseId: TLongintField;
    TableSalesDocsLinesUpdateDate: TDateTimeField;
    TableSalesDocsLinesUpdateUser: TStringField;

    TableReports: TGTable;
    TableReportsId: TAutoIncField;
    TableReportsReportType: TStringField;
    TableReportsDistribution: TSmallintField;
    TableReportsName: TStringField;
    TableReportsUpdateDate: TDateTimeField;
    TableReportsUpdateUser: TStringField;

    TableSalesCategoriesTaxes: TGTable;
    TableSalesCategoriesTaxesId: TAutoIncField;
    TableSalesCategoriesTaxesApplicable: TSmallintField;
    TableSalesCategoriesTaxesGroupId: TSmallintField;
    TableSalesCategoriesTaxesRequired: TSmallintField;
    TableSalesCategoriesTaxesSalesCategoryId: TLongintField;
    TableSalesCategoriesTaxesUpdateDate: TDateTimeField;
    TableSalesCategoriesTaxesUpdateUser: TStringField;

    TableQuotesLines: TGTable;
    TableQuotesLinesId: TAutoIncField;
    TableQuotesLinesDocLineId: TLongintField;
    TableQuotesLinesDeliveryDate: TDateTimeField;
    TableQuotesLinesOrderNum: TSmallintField;
    TableQuotesLinesUpdateDate: TDateTimeField;
    TableQuotesLinesUpdateUser: TStringField;

    TableSalesDocsLinesTaxes: TGTable;
    TableSalesDocsLinesTaxesId: TAutoIncField;
    TableSalesDocsLinesTaxesAmount: TLongintField;
    TableSalesDocsLinesTaxesLineId: TLongintField;
    TableSalesDocsLinesTaxesTaxId: TLongintField;
    TableSalesDocsLinesTaxesUpdateDate: TDateTimeField;
    TableSalesDocsLinesTaxesUpdateUser: TStringField;

    TableSalesInvoiceLines: TGTable;
    TableSalesInvoiceLinesId: TAutoIncField;
    TableSalesInvoiceLinesBatch: TStringField;
    TableSalesInvoiceLinesDocLineId: TLongintField;
    TableSalesInvoiceLinesOrderNum: TSmallintField;
    TablesalesinvoicelinesUpdateDate: Tdatetimefield;
    TableSalesInvoiceLinesUpdateUser: TStringField;

    TableAreas: TGTable;
    TableAreasId: TAutoIncField;
    TableAreasName: TStringField;
    TableAreasParentId: TLongintField;
    TableAreasDeliveryId: Tlongintfield;
    TableAreasUpdateDate: Tdatetimefield;
    TableAreasUpdateUser: TStringField;

    TableSalesInvoicesMoves: TGTable;
    TableSalesInvoicesMovesId: TAutoIncField;
    TableSalesInvoicesMovesmoveid: Tlongintfield;
    TableSalesInvoicesMovesSalesDocId: TLongintField;
    TableSalesInvoicesMovesSalesInvoiceId: TLongintField;
    TableSalesInvoicesMovesUpdatedate: Tdatetimefield;
    TableSalesInvoicesMovesUpdateUser: TStringField;

    TableSalesCategories: TGTable;
    TableSalesCategoriesId: TAutoIncField;
    TableSalesCategoriesName: TStringField;
    TableSalesCategoriesDefaultPurchasesAccountId: TLongintField;
    TableSalesCategoriesDefaultSalesAccountId: TLongintField;
    TableSalesCategoriesInvoiceLayoutId: TLongintField;

    TableSalesInvoicesValidated1: TSmallintField;
    TableSalesCategoriesDeliveryBillLayoutId: TLongintField;
    TableSalesCategoriesOrderLayoutId: TLongintField;
    TableSalesCategoriesQuoteLayoutId: TLongintField;
    TableSalesCategoriesUpdateDate: TDateTimeField;
    TableSalesCategoriesUpdateUser: TStringField;

    TableTaxes: TGTable;
    TableTaxesId: TAutoIncField;
    TableTaxesSalesPaidAccountId: TLongintField;
    TableTaxesName: TStringField;
    TableTaxesCode: TStringField;
    TableTaxesgroupid: Tsmallintfield;
    TableTaxesrate: Tlongintfield;
    TableTaxesSalesAccountId: TLongintField;
    TableTaxesSalesDefault: TSmallintField;
    TableTaxesUpdateDate: TDateTimeField;
    TableTaxesUpdateUser: TStringField;

    TableCustomerAddresses: TGTable;
    TableCustomerAddressesId: TAutoIncField;
    TableCustomerAddressesAddress1: Tstringfield;
    TableCustomerAddressesAddress2: Tstringfield;
    TableCustomerAddressesCity: Tstringfield;
    TableCustomerAddressesCustomerid: Tlongintfield;
    TableCustomerAddressesPostcode: Tstringfield;
    TableCustomerAddressesCountryId: TLongintField;
    TableCustomerAddressesSalesCategoryId: TLongintField;
    TableCustomerAddressesAreaId: Tlongintfield;
    TableCustomerAddressesEdiCode: TStringField;
    TableCustomerAddressesUpdateDate: Tdatetimefield;
    TableCustomerAddressesUpdateUser: TStringField;

    TableCustomers: TGTable;
    TableCustomersId: TAutoIncField;
    TableCustomersAccountCode: TStringField;
    TableCustomersGroupName: TStringField;
    TableCustomersaccountid: Tlongintfield;
    TableCustomersgroupid: Tlongintfield;
    TableCustomersmainaddressid: Tlongintfield;
    TableCustomersmaincontactid: Tlongintfield;
    TableCustomersname: Tstringfield;
    TableCustomerssalescategoryid: Tlongintfield;
    TableCustomerstariffid: Tlongintfield;
    TableCustomersInvoicingschedule: Tsmallintfield;
    TableCustomersInvoiceLayoutId: TLongintField;
    TableCustomersDeliveryBillLayoutId: TLongintField;
    TableCustomersMainDeliveryAddressid: Tlongintfield;
    TableCustomersMainDeliveryContactid: Tlongintfield;
    TableCustomersMainContactName: TStringField;
    TableCustomersMainAddressCityCountry: TStringField;
    TableCustomerspaymentmodeid: Tlongintfield;
    TableCustomersTariffName: TStringField;
    TableCustomersSalesCategoryName: TStringField;
    TableCustomersPaymentModeName: TStringField;
    TableCustomerslockedaccount: Tsmallintfield;
    TableCustomersOrderLayoutId: TLongintField;
    TableCustomersQuoteLayoutId: TLongintField;
    TableCustomersCustomerEdiCode: TStringField;
    TableCustomersRecipientEdiCode: TStringField;
    TableCustomersUpdatedate: Tdatetimefield;
    TableCustomersUpdateUser: TStringField;

    TableCountriesImport: TGTable;
    TableCountriesImportCountryCode: TStringField;
    TableCountriesImportCountryName: TStringField;
    TableCountriesImportUserLanguage: TStringField;
    TableCountriesImportUpdateDate: TDateTimeField;
    TableCountriesImportUpdateUser: TStringField;

    TableCountries: TGTable;
    TableCountriesId: TAutoIncField;
    TableCountriesCountryName: Tstringfield;
    TableCountriesUserlanguage: Tstringfield;
    TableCountriesCountryCodeId: TLongintField;
    TableCountriesUpdatedate: Tdatetimefield;
    TableCountriesUpdateUser: TStringField;

    TableCountryCodes: TGTable;
    TableCountryCodesId: TAutoIncField;
    TableCountryCodesCode: TStringField;
    TableCountryCodesUpdatedate: Tdatetimefield;
    TableCountryCodesUpdateUser: TStringField;

    TableCustomerGroups: TGTable;
    TableCustomerGroupsId: TAutoIncField;
    TableCustomerGroupsColor: Tlongintfield;
    TableCustomerGroupsName: Tstringfield;
    TableCustomerGroupsParentid: Tlongintfield;
    TableCustomerGroupsUpdateDate: Tdatetimefield;
    TableCustomerGroupsUpdateUser: TStringField;

    TableContactTitles: TGTable;
    TableContactTitlesId: TAutoIncField;
    TableContactTitlesName: TStringField;
    TableContactTitlesUpdateDate: TDateTimeField;
    TableContactTitlesUpdateUser: TStringField;

    TableBankStatements: TGTable;
    TableBankStatementsId: TAutoIncField;
    TableBankStatementsJournalid: Tlongintfield;
    TableBankStatementsAmount: Tlargeintfield;
    TableBankStatementsDate: Tdatetimefield;
    TableBankStatementsText: Tstringfield;
    TableBankStatementsUpdateDate: Tdatetimefield;
    TableBankStatementsUpdateUser: TStringField;

    TableBankStatementsMoveLines: TGTable;
    TableBankStatementsMoveLinesId: TAutoIncField;
    TableBankStatementsMoveLinesBankStatementId: Tlongintfield;
    TableBankStatementsmovelinesmovelineid: Tlongintfield;
    TableBankStatementsMoveLinesUpdateDate: Tdatetimefield;
    TableBankStatementsMoveLinesUpdateUser: TStringField;

    TableAccounts: TGTable;
    TableAccountsId: TAutoIncField;
    TableAccountsANouveau: TSmallintField;
    TableAccountsHeader: TSmallintField;
    TableAccountsReconciliation: TSmallintField;
    TableAccountsName: TStringField;
    TableAccountsAccount: TStringField;
    TableAccountsUpdatedate: Tdatetimefield;
    TableAccountsUpdateUser: TStringField;

    TableMoveLinesTemplates: TGTable;
    TableMoveLinesTemplatesId: TAutoIncField;
    TableMoveLinesTemplatesAccountId: TLongintField;
    TableMoveLinesTemplatesSequenceNumber: TSmallintField;
    TableMoveLinesTemplatesComputation: TStringField;
    TableMoveLinesTemplatesLineNumber: TLongintField;
    TableMoveLinesTemplatesNoCredit: TSmallintField;
    TableMoveLinesTemplatesNoDebit: TSmallintField;
    TableMoveLinesTemplatesTemplateNumber: TLongintField;
    TableMoveLinesTemplatesUpdateDate: TDateTimeField;
    TableMoveLinesTemplatesUpdateUser: TStringField;

    TableMoves: TGTable;
    TableMovesId: TAutoIncField;
    TableMovesJournalId: TLongintField;
    TableMovesMoveDate: Tdatefield;
    TableMovesMoveText: Tstringfield;
    TableMovesEntryDate: TDateTimeField;
    TableMovesUpdateDate: Tdatetimefield;
    TableMovesUpdateUser: TStringField;

    TableMoveLines: TGTable;
    TableMoveLinesAmount: Tlargeintfield;
    TableMoveLinesLinenumber: Tlongintfield;
    TableMoveLinesMovenumber: Tlongintfield;
    TableMoveLinesAccountId: TLongintField;
    TableMoveLinesUpdateDate: Tdatetimefield;
    TableMoveLinesUpdateUser: TStringField;

    TableJournals: TGTable;
    TableJournalsId: TAutoIncField;
    TableJournalsCode: TStringField;
    TableJournalsLinkedAccountId: TLongintField;
    TableJournalsCloseDate: TDateTimeField;
    TableJournalsJournalClass: TSmallintField;
    TableJournalsManualEntry: TSmallintField;
    TableJournalsName: TStringField;
    TableJournalsUpdateDate: Tdatetimefield;
    TableJournalsUpdateUser: TStringField;

    TableMoveTemplates: TGTable;
    TableMoveTemplatesId: TAutoIncField;
    TableMoveTemplatesAmount: TStringField;
    TableMoveTemplatesJournalId: TLongintField;
    TableMoveTemplatesJournalClass: TSmallintField;
    TableMoveTemplatesLanguage: TStringField;
    TableMoveTemplatesMoveText: TStringField;
    TableMoveTemplatesTemplateName: TStringField;
    TableMoveTemplatesUpdatedate: Tdatetimefield;
    TableMoveTemplatesUpdateUser: TStringField;

    TableReconciliations: TGTable;
    TableReconciliationsmovelineid: Tlongintfield;
    TableReconciliationsreconciliationstring: Tstringfield;
    TableReconciliationsEntryDate: TDateTimeField;
    TablereconciliationsUpdateDate: Tdatetimefield;
    TableReconciliationsUpdateUser: TStringField;

    TableReportDefinitions: TGTable;
    TableReportDefinitionsId: TAutoIncField;
    TableReportDefinitionsReportId: TLongintField;
    TableReportdefinitionsitemname: Tstringfield;
    TableReportdefinitionsitemorder: Tlongintfield;
    TableReportdefinitionsitemtype: Tsmallintfield;
    TableReportdefinitionsitemvalue: Tstringfield;
    TableReportdefinitionsreporttype: Tstringfield;
    TableReportDefinitionsDuplicate: TSmallintField;
    TableReportdefinitionsUpdateDate: Tdatetimefield;
    TableReportDefinitionsUpdateUser: TStringField;

    TableReportlayouts: TGTable;
    TableReportLayoutsId: TAutoIncField;
    TableReportLayoutsDistribution: TSmallintField;
    TableReportLayoutsLrf_Xml: TMemoField;
    TableReportlayoutslayoutname: Tstringfield;
    TableReportlayoutsreporttype: Tstringfield;
    TableReportlayoutsUpdatedate: Tdatetimefield;
    TableReportLayoutsUpdateUser: TStringField;

    TableTariffs: TGTable;
    TableTariffsId: TAutoIncField;
    TableTariffsName: TStringField;
    TableTariffsUpdateDate: TDateTimeField;
    TableTariffsUpdateUser: TStringField;

    TableUnits: TGTable;
    TableUnitsCode: TStringField;
    TableUnitsId: Tautoincfield;
    TableUnitsId1: TAutoIncField;
    TableUnitsId2: TAutoIncField;
    TableUnitsId3: TAutoIncField;
    TableUnitsId4: TAutoIncField;
    TableUnitsId5: TAutoIncField;
    TableUnitsPlural: TStringField;
    TableUnitsSingular: TStringField;
    TableUnitsUpdateDate: Tdatetimefield;
    TableUnitsUpdateUser: TStringField;

    TableSalesInvoicesTaxesPayments: TGTable;
    TableSalesInvoicesTaxesPaymentsId: TAutoIncField;
    TableSalesInvoicesTaxesPaymentsTaxId: TLongintField;
    TableSalesInvoicesTaxesPaymentsDocId: TLongintField;
    TableSalesInvoicesTaxesPaymentsMoveId: TLongintField;
    TableSalesInvoicesTaxesPaymentsUpdateDate: TDateTimeField;
    TableSalesInvoicesTaxesPaymentsUpdateUser: TStringField;

    TableProductsStocks: TGTable;
    TableProductsStocksId: TAutoIncField;
    TableProductsStocksDate_checked: TDateTimeField;
    TableProductsStocksProductId: TLongintField;
    TableProductsStocksWarehouseId: TLongintField;
    TableProductsStocksQty_checked: TLongintField;
    TableProductsStocksQty_delivered: TLongintField;
    TableProductsStocksQty_ordered: TLongintField;
    TableProductsStocksQty_quoted: TLongintField;
    TableProductsStocksUpdateDate: TDateTimeField;
    TableProductsStocksUpdateUser: TStringField;

    TableWarehouses: TGTable;
    TableWarehousesId: TAutoIncField;
    TableWarehousesName: TStringField;
    TableWarehousesUpdateDate: TDateTimeField;
    TableWarehousesUpdateUser: TStringField;

    procedure DataModuleCreate(Sender: TObject);
  end;

var
  DataModule1: TDataModule1;

implementation

{$R *.lfm}

uses
  Variants,
  GTranslations,
  UnitAboutBase,
  UnitImportCommon;

//----------------------------------------------------------------------------
//  Prevents issues when let connected in Design mode
//----------------------------------------------------------------------------
procedure TDataModule1.DataModuleCreate(Sender: TObject);

begin
  DB.Connected := False;
end;

initialization
  Assert(Database_version_expected <= Version);

end.
