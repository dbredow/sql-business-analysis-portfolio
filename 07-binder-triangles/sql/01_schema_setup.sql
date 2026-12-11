/* Project 07 - Binder Triangles | MySQL 8.0+ */
CREATE DATABASE IF NOT EXISTS Binder_triangles;
USE Binder_triangles;

CREATE TABLE Binder_family (
  BinderFamilyID INT PRIMARY KEY AUTO_INCREMENT,
  BinderFamilyName VARCHAR(100) NOT NULL,
  BusinessClass VARCHAR(50) NOT NULL,
  CreatedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE Binder_Agreement (
  BinderAgreementID INT PRIMARY KEY AUTO_INCREMENT,
  BinderFamilyID INT NOT NULL,
  YOA INT NOT NULL,
  UMR VARCHAR(100) NOT NULL,
  AgreementNumber VARCHAR(100) NOT NULL,
  InceptionDate DATE NOT NULL,
  ExpiryDate DATE NOT NULL,
  CONSTRAINT fk_binder_agreement_family FOREIGN KEY (BinderFamilyID) REFERENCES Binder_family(BinderFamilyID),
  CONSTRAINT uq_binder_family_yoa UNIQUE (BinderFamilyID, YOA),
  CONSTRAINT chk_binder_agreement_dates CHECK (ExpiryDate > InceptionDate)
);
CREATE TABLE Premium_Bdx (
  PremiumRecordID INT PRIMARY KEY AUTO_INCREMENT,
  BinderAgreementID INT NOT NULL,
  ProductClass VARCHAR(20) NOT NULL,
  ReportingMonth DATE NOT NULL,
  GrossPremium DECIMAL(15,2) NOT NULL,
  NetPremium DECIMAL(15,2) NOT NULL,
  CreatedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_premium_agreement_product_month UNIQUE (BinderAgreementID, ProductClass, ReportingMonth),
  CONSTRAINT fk_premium_binder_agreement FOREIGN KEY (BinderAgreementID) REFERENCES Binder_Agreement(BinderAgreementID),
  CONSTRAINT chk_premium_product_class CHECK (ProductClass IN ('Travel','PA'))
);
CREATE TABLE Claims_Bdx (
  ClaimRecordID INT PRIMARY KEY AUTO_INCREMENT,
  BinderAgreementID INT NOT NULL,
  ProductClass VARCHAR(20) NOT NULL,
  ReportingMonth DATE NOT NULL,
  PaidClaims DECIMAL(15,2) NOT NULL,
  OutstandingReserves DECIMAL(15,2) NOT NULL,
  CreatedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_claims_agreement_product_month UNIQUE (BinderAgreementID, ProductClass, ReportingMonth),
  CONSTRAINT fk_claims_binder_agreement FOREIGN KEY (BinderAgreementID) REFERENCES Binder_Agreement(BinderAgreementID),
  CONSTRAINT chk_claims_product_class CHECK (ProductClass IN ('Travel','PA'))
);

INSERT INTO Binder_family (BinderFamilyName, BusinessClass) VALUES ('PPP Travel & PA','Travel & PA');
INSERT INTO Binder_Agreement
  (BinderFamilyID, YOA, UMR, AgreementNumber, InceptionDate, ExpiryDate)
VALUES
  (1,2021,'PPP0610XXXX12321','PPP0610XXXX12321','2021-01-01','2021-12-31'),
  (1,2022,'PPP0610XXXX12322','PPP0610XXXX12322','2022-01-01','2022-12-31'),
  (1,2023,'PPP0610XXXX12323','PPP0610XXXX12323','2023-01-01','2023-12-31'),
  (1,2024,'PPP0610XXXX12324','PPP0610XXXX12324','2024-01-01','2024-12-31'),
  (1,2025,'PPP0610XXXX12325','PPP0610XXXX12325','2025-01-01','2025-12-31'),
  (1,2026,'PPP0610XXXX12326','PPP0610XXXX12326','2026-01-01','2026-12-31');
