const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { FieldValue, getFirestore } = require("firebase-admin/firestore");
const { HttpsError, onCall } = require("firebase-functions/v2/https");

initializeApp();

const db = getFirestore();

exports.manageBookhubUser = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Sign in as an administrator.");
  }

  const callerId = request.auth.uid;
  const callerSnapshot = await db.collection("users").doc(callerId).get();
  const caller = callerSnapshot.data();
  if (caller?.role !== "admin" || caller?.isDisabled === true) {
    throw new HttpsError("permission-denied", "Administrator access is required.");
  }

  const { action, uid } = request.data ?? {};
  if (typeof uid !== "string" || uid.length === 0) {
    throw new HttpsError("invalid-argument", "A target user ID is required.");
  }
  if (uid === callerId) {
    throw new HttpsError("failed-precondition", "You cannot manage your own account.");
  }

  const userRef = db.collection("users").doc(uid);
  const targetSnapshot = await userRef.get();
  if (!targetSnapshot.exists) {
    throw new HttpsError("not-found", "The user profile does not exist.");
  }
  const target = targetSnapshot.data();
  const actor = {
    actorId: callerId,
    actorEmail: caller.email ?? request.auth.token.email ?? "",
    createdAt: FieldValue.serverTimestamp(),
  };
  const activityRef = db.collection("admin_activity").doc();

  if (action === "setRole") {
    const role = request.data.role;
    if (!["admin", "customer"].includes(role)) {
      throw new HttpsError("invalid-argument", "Role must be admin or customer.");
    }
    await db.runTransaction(async (transaction) => {
      const current = await transaction.get(userRef);
      if (!current.exists) {
        throw new HttpsError("not-found", "The user profile does not exist.");
      }
      const admins = await transaction.get(
        db.collection("users").where("role", "==", "admin"),
      );
      const otherActiveAdmins = admins.docs.filter(
        (doc) => doc.id !== uid && doc.data().isDisabled !== true,
      );
      if (
        current.data().role === "admin" &&
        current.data().isDisabled !== true &&
        role !== "admin" &&
        otherActiveAdmins.length === 0
      ) {
        throw new HttpsError(
          "failed-precondition",
          "The last active administrator cannot be demoted.",
        );
      }
      transaction.update(userRef, {
        role,
        updatedAt: FieldValue.serverTimestamp(),
      });
      transaction.set(activityRef, {
        ...actor,
        action: role === "admin" ? "user_role_granted" : "user_role_removed",
        targetId: uid,
        targetName: target.fullName ?? "",
        targetEmail: target.email ?? "",
        details: `role: ${current.data().role ?? "customer"} -> ${role}`,
      });
    });
    return { success: true };
  }

  if (action === "setDisabled") {
    const disabled = request.data.disabled;
    if (typeof disabled !== "boolean") {
      throw new HttpsError("invalid-argument", "A disabled status is required.");
    }
    const authUser = await getAuth().getUser(uid);
    if (authUser.disabled === disabled && target.isDisabled === disabled) {
      return { success: true };
    }
    await getAuth().updateUser(uid, { disabled });
    try {
      await db.runTransaction(async (transaction) => {
        const current = await transaction.get(userRef);
        if (!current.exists) {
          throw new HttpsError("not-found", "The user profile does not exist.");
        }
        if (disabled && current.data().role === "admin") {
          const admins = await transaction.get(
            db.collection("users").where("role", "==", "admin"),
          );
          const otherActiveAdmins = admins.docs.filter(
            (doc) => doc.id !== uid && doc.data().isDisabled !== true,
          );
          if (
            current.data().isDisabled !== true &&
            otherActiveAdmins.length === 0
          ) {
            throw new HttpsError(
              "failed-precondition",
              "The last active administrator cannot be disabled.",
            );
          }
        }
        transaction.update(userRef, {
          isDisabled: disabled,
          updatedAt: FieldValue.serverTimestamp(),
        });
        transaction.set(activityRef, {
          ...actor,
          action: disabled ? "user_disabled" : "user_enabled",
          targetId: uid,
          targetName: target.fullName ?? "",
          targetEmail: target.email ?? "",
        });
      });
    } catch (error) {
      await getAuth().updateUser(uid, { disabled: authUser.disabled });
      throw error;
    }
    return { success: true };
  }

  if (action === "delete") {
    const authUser = await getAuth().getUser(uid).catch((error) => {
      if (error.code === "auth/user-not-found") return null;
      throw error;
    });
    try {
      await db.runTransaction(async (transaction) => {
        const current = await transaction.get(userRef);
        if (!current.exists) {
          throw new HttpsError("not-found", "The user profile does not exist.");
        }
        if (
          current.data().role === "admin" &&
          current.data().isDisabled !== true
        ) {
          const admins = await transaction.get(
            db.collection("users").where("role", "==", "admin"),
          );
          const otherActiveAdmins = admins.docs.filter(
            (doc) => doc.id !== uid && doc.data().isDisabled !== true,
          );
          if (otherActiveAdmins.length === 0) {
            throw new HttpsError(
              "failed-precondition",
              "The last active administrator cannot be deleted.",
            );
          }
        }
        transaction.update(userRef, {
          isDisabled: true,
          deletionPending: true,
          updatedAt: FieldValue.serverTimestamp(),
        });
        transaction.set(activityRef, {
          ...actor,
          action: "user_deletion_started",
          targetId: uid,
          targetName: target.fullName ?? "",
          targetEmail: target.email ?? "",
        });
      });
      if (authUser) await getAuth().deleteUser(uid);
    } catch (error) {
      if (authUser) {
        await getAuth().updateUser(uid, { disabled: authUser.disabled });
      }
      await userRef.update({
        isDisabled: target.isDisabled ?? false,
        deletionPending: FieldValue.delete(),
      });
      throw error;
    }
    await db.recursiveDelete(userRef);
    await db.collection("admin_activity").add({
      ...actor,
      action: "user_deleted",
      targetId: uid,
      targetName: target.fullName ?? "",
      targetEmail: target.email ?? "",
      details: "Private user profile data deleted; order records retained.",
    });
    return { success: true };
  }

  throw new HttpsError("invalid-argument", "Unsupported user management action.");
});
