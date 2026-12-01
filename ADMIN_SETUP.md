# BookHub admin setup

The app contains the admin dashboard at `/admin`. It becomes available only
when the authenticated user's Firestore profile has `role: "admin"`.

## One-time Firebase steps

1. Open the Firebase console for the `bookhub-99` project.
2. In **Authentication → Users**, create an Email/Password user:
   - Email: `admin1234@bookhub.com`
   - Password: `123456`
3. Copy that user's UID.
4. In **Firestore Database → users**, create or edit the document with that
   UID. Its required fields are:

   ```json
   {
     "uid": "COPIED_UID",
     "fullName": "BookHub Admin",
     "email": "admin1234@bookhub.com",
     "phone": "",
     "photoUrl": "",
     "role": "admin"
   }
   ```

5. Deploy the new Firestore rules and index configuration from this project:

   ```shell
   firebase deploy --only firestore
   ```

After signing in, open **Profile → Admin dashboard**.

## Operational note

Orders created before this change exist only at
`users/{uid}/orders/{orderId}`. New orders are also copied to the top-level
`orders` collection, which is what the dashboard uses. Existing historical
orders will not appear in the dashboard unless they are migrated once.
