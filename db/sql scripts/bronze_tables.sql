create table bronze.Expenses (
      ExpenseId varchar(40) null
    , CompetenceDate date null
    , PaymentDate date
    , Category varchar(100)
    , Subcategory varchar(100)
    , StatementGroup varchar(50)
    , SupplierName varchar(100)
    , SupplierCnpj varchar(100)
    , PaymentMethod varchar(30)
    , Amount float
    , status varchar(20)
);

create table bronze.Revenue (
    SaleId varchar(40),
    SaleDate date,
    CustomerId varchar(40),
    CustomerType varchar(30),
    CustomerName varchar(100),
    Document varchar(30),
    Email varchar(50),
    Address varchar(150),
    SaleCategory varchar(50),
    Product varchar(50),
    UnitPrice float,
    Quantity int,
    PaymentMethod varchar(30),
    SaleAmount float
)
