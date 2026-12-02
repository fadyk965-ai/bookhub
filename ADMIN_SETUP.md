# BookHub admin setup

The app contains the admin dashboard at `/admin`. It becomes available only
when the authenticated user's Firestore profile has `role: "admin"`.

## One-time Firebase steps

1. Open the Firebase console for the `bookhub-99` project.
2. In **Authentication → Users**, create an Email/Password user with an email
   you control and a unique, strong password. Do not commit credentials.
3. Copy that user's UID.
4. In **Firestore Database → users**, create or edit the document with that
   UID. Its required fields are:

   ```json
   {
     "uid": "COPIED_UID",
     "fullName": "BookHub Admin",
     "email": "ADMIN_EMAIL",
     "phone": "",
     "photoUrl": "",
     "role": "admin"
   }
   ```

5. Deploy the Firestore rules, indexes, and Storage rules from this project:

   ```shell
   firebase deploy --only firestore,storage
   ```

After signing in, open **Profile → Admin dashboard**.

The admin dashboard includes time-period sales summaries, recent sales bars,
top-selling books and categories, overdue/low-stock alerts, searchable and
filterable orders, bulk order status updates, CSV copy/export, order status
history, internal admin notes and admin activity, customer summaries, category
management, and book search/sorting, quick stock changes, cover uploads, and
archive/restore.

The `book_covers` Storage rules allow public reads and restrict image uploads
to admins, with a 5 MB size limit. Deploy these rules before using cover upload.
Book archives use `isArchived: true`; catalog queries hide archived books while
existing records without that field remain visible.

## User management

The Users tab can grant/remove admin access, disable/enable accounts, delete
accounts, send Firebase password-reset emails, and open an email draft in the
device's mail application. Role changes, account status changes, and deletion
are performed by the `manageBookhubUser` callable Cloud Function. The function
protects the last active administrator and prevents an admin from managing their
own account. Deleting a user removes their Firebase Auth account and private
Firestore profile/subcollections; top-level order records are retained.

Install the Functions dependencies and deploy the backend and updated Firestore
rules before using these controls:

```shell
cd functions
npm install
cd ..
firebase deploy --only functions,firestore
```

Cloud Functions uses the Node.js 22 runtime.

Disabled accounts cannot sign in; Firestore rules also deny their access to
private account data and writes while leaving their own profile readable. Do
not rely on the client UI alone to enforce user status.

## Operational note

Orders created before this change exist only at
`users/{uid}/orders/{orderId}`. New orders are also copied to the top-level
`orders` collection, which is what the dashboard uses. Existing historical
orders will not appear in the dashboard unless they are migrated once.
