/** 
 * HOW TO DEPLOY BACKGROUND PUSH NOTIFICATIONS FOR AMERICAN BURGER
 * 
 * You asked how to ensure the Customer's lock-screen rings whenever the 
 * Admin bumps their order "Pending -> Preparing -> Ready". Here is the 
 * EXACT server code you must deploy to your Firebase project to intercept 
 * these updates and fire the Push payloads automatically!
 * 
 * STEPS TO DEPLOY:
 * 1. Open your terminal in this directory and type: 
 *    `firebase init functions` 
 *    (Select JavaScript)
 * 2. It will create a folder called 'functions'. Replace the contents of 
 *    'functions/index.js' with the code below!
 * 3. Open terminal in 'functions/' and type: 
 *    `npm install firebase-admin firebase-functions`
 * 4. Finally, deploy it to your server: 
 *    `firebase deploy --only functions`
 */

const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

exports.sendOrderUpdateNotification = functions.firestore
  .document("orders/{orderId}")
  .onUpdate(async (change, context) => {
    const newValue = change.after.data();
    const previousValue = change.before.data();
    const orderId = context.params.orderId;
    
    // Only send if the Status literally changed (Pending -> Preparing)
    if (newValue.status === previousValue.status) return null;

    const userId = newValue.userId;
    const newStatus = newValue.status;

    try {
      // 1. Grab the Customer's Profile mapping their unique Device Token
      const userDoc = await admin.firestore().collection("users").doc(userId).get();
      if (!userDoc.exists) return null;

      const fcmToken = userDoc.data().fcmToken;
      if (!fcmToken) return null; // No token stored

      // 2. Draft the Native OS Notification 
      const payload = {
        notification: {
          title: "Order Status Updated!",
          body: `Your American Burger order (${orderId.substring(0,5).toUpperCase()}) is now ${newStatus.toUpperCase()}`,
          sound: "default",
          badge: "1"
        },
      };

      // 3. Push it directly to their specific hardware!
      return await admin.messaging().sendToDevice(fcmToken, payload);
    } catch (error) {
      console.error("Error sending notification:", error);
      return null;
    }
  });
