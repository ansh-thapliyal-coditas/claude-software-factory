# Equipment desk: requirements (version 2)

Our office lends equipment (laptops, projectors, cables) to staff. Today this is a spreadsheet. We want a small web application.

## 1. Users
The application runs on our internal network. There is no login in the first version. Everyone who can open it can do everything.

## 2. Equipment
2.1 The desk can add an item with a name, a category and an optional serial number. The name is mandatory and at most 100 characters. Two items cannot have the same serial number.
2.2 The start page lists all items with name, category and whether they are available.

## 3. Loans
3.1 The desk can lend an item to a person by entering the person's name.
3.2 An item can be on loan to only one person at a time.
3.3 The desk can mark a loan as returned.
3.4 Overdue loans are shown in red. A loan is overdue after 14 days.
3.5 The desk can download the open loans as a CSV file.

## 4. Shared equipment
Cables and adapters can be on loan to several people at the same time.

## 5. Technical
Java with Spring Boot, Angular, PostgreSQL. The item list must load in under one second with 5,000 items.

## 6. Not needed now
Email reminders, reports, mobile app.
