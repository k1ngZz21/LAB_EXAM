# BookTrack

BookTrack is a responsive Flutter library inventory manager for desktop, tablet, and mobile.

## Features

- Dashboard with live inventory totals, borrowing activity, recent transactions, and low-stock alerts.
- Book and category management with search, filters, sorting, validation, and delete confirmation.
- Borrower checkout and return workflows that keep available and borrowed copies in sync.
- Separate borrow and return transaction history, overdue tracking, and inventory reports.
- CSV report export by copying a spreadsheet-ready inventory report to the clipboard.
- Local persistence using shared preferences, so records survive app restarts and web refreshes.

## Run locally

```sh
flutter pub get
flutter run
```

For a browser build:

```sh
flutter run -d chrome
```

Run the widget tests and static analysis with:

```sh
flutter test
flutter analyze
```

The demo data is created the first time the app runs. All subsequent changes are saved locally on the device or browser and are not synchronized to a server.
