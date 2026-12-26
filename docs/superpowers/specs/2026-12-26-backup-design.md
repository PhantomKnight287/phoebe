# Backup and restore

The user chose both on 2026-12-26: a file they save, and the same file kept up
to date every week.

- One file, `Phoebe backup.phoebe`, is a SQLCipher database locked with the
  user's password: a full copy of the data and the pictures chosen for vendors.
  SQLCipher does it (`sqlcipher_export`, PBKDF2-SHA512, AES-256), so no new
  dependency, and the file can be opened without Phoebe. Differs from plan §10
  (Argon2id and AES-GCM through `cryptography`).
- Every backup is opened again and compared before it replaces the last one, and
  read back after it is saved.
- The place is a file the user creates once (Drive allows that, not folders).
  Weekly: a Dart task makes the copy, a Kotlin worker saves it.
- The weekly copy never replaces one with twice its payments: after a loss, the
  good backup must survive. The user is asked instead.
- Restore: password, a summary, fingerprint; then the app restarts on the
  restored data. What was there is kept and can be brought back.
- Left out of the file: the Gmail app password and the database key.
- Android's own backup is off: it would restore a database without its key.
- Setting it up needs the fingerprint, or anyone holding the unlocked phone could
  take a copy with a password of their own.
