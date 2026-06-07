const functions = require('firebase-functions');
const admin = require('firebase-admin');
const axios = require('axios');
const formData = require('form-data');

admin.initializeApp();

const STORE_ID = process.env.SSLCOMMERZ_STORE_ID || 'YOUR_STORE_ID';
const STORE_PASSWD = process.env.SSLCOMMERZ_STORE_PASSWD || 'YOUR_STORE_PASSWORD';
const IS_LIVE = process.env.SSLCOMMERZ_IS_LIVE === 'true'; // Set via environment variables

const BASE_URL = IS_LIVE 
    ? 'https://securepay.sslcommerz.com' 
    : 'https://sandbox.sslcommerz.com';

/**
 * Initiates a payment session with SSLCommerz.
 * Returns the GatewayPageURL to the Flutter app.
 */
exports.initiateSSLPayment = functions.https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'User must be logged in.');
    }

    const { orderId, amount, customerName, customerPhone, customerEmail } = data;
    const tran_id = `TRAN_${orderId}_${Date.now()}`;

    const form = new formData();
    form.append('store_id', STORE_ID);
    form.append('store_passwd', STORE_PASSWD);
    form.append('total_amount', amount.toString());
    form.append('currency', 'BDT');
    form.append('tran_id', tran_id);
    
    // Callback URLs - Replace with your project functions URL after deployment
    const projectUrl = `https://us-central1-${process.env.GCLOUD_PROJECT}.cloudfunctions.net`;
    form.append('success_url', `${projectUrl}/sslPaymentCallback?status=success&orderId=${orderId}`);
    form.append('fail_url', `${projectUrl}/sslPaymentCallback?status=fail&orderId=${orderId}`);
    form.append('cancel_url', `${projectUrl}/sslPaymentCallback?status=cancel&orderId=${orderId}`);
    form.append('ipn_url', `${projectUrl}/sslPaymentIPN`);

    form.append('cus_name', customerName || 'American Burger Customer');
    form.append('cus_email', customerEmail || 'customer@example.com');
    form.append('cus_add1', 'Dhaka');
    form.append('cus_city', 'Dhaka');
    form.append('cus_postcode', '1000');
    form.append('cus_country', 'Bangladesh');
    form.append('cus_phone', customerPhone || '01700000000');

    form.append('shipping_method', 'NO');
    form.append('product_name', 'Food Order');
    form.append('product_category', 'Food');
    form.append('product_profile', 'general');

    try {
        const response = await axios.post(`${BASE_URL}/gwprocess/v4/api.php`, form, {
            headers: form.getHeaders()
        });

        if (response.data.status === 'SUCCESS') {
            // Save the transaction ID to the order for validation later
            await admin.firestore().collection('orders').doc(orderId).update({
                sslTransactionId: tran_id,
                updatedAt: admin.firestore.FieldValue.serverTimestamp()
            });
            return response.data;
        } else {
            console.error('SSLCommerz Error:', response.data);
            return response.data;
        }
    } catch (error) {
        console.error('Handshake Error:', error);
        throw new functions.https.HttpsError('internal', error.message);
    }
});

/**
 * Handles the redirect callbacks from SSLCommerz.
 * Displays a simple HTML success/fail message and triggers a redirect back to the app schema if possible,
 * or simply tells the user to return to the app.
 */
exports.sslPaymentCallback = functions.https.onRequest(async (req, res) => {
    const { status, orderId } = req.query;
    const val_id = req.body.val_id;

    if (status === 'success' && val_id) {
        // Validate the payment with SSLCommerz
        try {
            const validationResponse = await axios.get(`${BASE_URL}/validator/api/validationserverAPI.php`, {
                params: {
                    val_id: val_id,
                    store_id: STORE_ID,
                    store_passwd: STORE_PASSWD,
                    format: 'json'
                }
            });

            if (validationResponse.data.status === 'VALID' || validationResponse.data.status === 'VALIDATED') {
                // Update Firestore order
                await admin.firestore().collection('orders').doc(orderId).update({
                    isPaid: true,
                    paymentStatus: 'PAID',
                    paymentResponse: JSON.stringify(validationResponse.data),
                    updatedAt: admin.firestore.FieldValue.serverTimestamp()
                });

                res.send(`
                    <html>
                        <head><title>Payment Success</title></head>
                        <body style="text-align: center; font-family: sans-serif; padding-top: 50px;">
                            <h1 style="color: green;">✔ Payment Successful!</h1>
                            <p>Taking you back to American Burger...</p>
                            <script>
                                setTimeout(() => {
                                    window.location.href = "americanburger://payment/success";
                                }, 2000);
                            </script>
                        </body>
                    </html>
                `);
                return;
            }
        } catch (error) {
            console.error('Validation Error:', error);
        }
    }

    // Handle Fail/Cancel or Invalid
    res.send(`
        <html>
            <head><title>Payment Incomplete</title></head>
            <body style="text-align: center; font-family: sans-serif; padding-top: 50px;">
                <h1 style="color: red;">✘ Payment Incomplete</h1>
                <p>Status: ${status || 'Unknown'}</p>
                <p>Please return to the app and try again.</p>
                <script>
                    setTimeout(() => {
                        window.location.href = "americanburger://payment/fail";
                    }, 2000);
                </script>
            </body>
        </html>
    `);
});

/**
 * Sends a notification to the Customer when their order status is updated (e.g. Preparing, Ready).
 */
exports.sendOrderUpdateNotification = functions.firestore
  .document("orders/{orderId}")
  .onUpdate(async (change, context) => {
    const newValue = change.after.data();
    const previousValue = change.before.data();
    const orderId = context.params.orderId;
    
    if (newValue.status === previousValue.status) return null;

    try {
      const userDoc = await admin.firestore().collection("users").doc(newValue.userId).get();
      if (!userDoc.exists) return null;

      const fcmToken = userDoc.data().fcmToken;
      if (!fcmToken) return null;

      const payload = {
        notification: {
          title: "Order Update! 🍔",
          body: `Order #${orderId.substring(0,5).toUpperCase()} is now ${newValue.status.toUpperCase()}`,
          sound: "default",
        },
        android: {
            priority: 'high',
            notification: {
                channelId: 'high_importance_channel',
                clickAction: 'FLUTTER_NOTIFICATION_CLICK'
            }
        }
      };

      return await admin.messaging().send({ token: fcmToken, ...payload });
    } catch (error) {
      console.error("Error sending update notification:", error);
      return null;
    }
  });

/**
 * Sends an urgent notification to all Staff members when a new order is placed.
 */
exports.notifyStaffOnNewOrder = functions.firestore
  .document("orders/{orderId}")
  .onCreate(async (snapshot, context) => {
    const orderData = snapshot.data();
    const orderId = context.params.orderId;

    try {
      // 1. Get all staff/admin tokens
      const staffSnapshot = await admin.firestore()
          .collection("users")
          .where("role", "in", ["admin", "staff"])
          .get();

      const tokens = [];
      staffSnapshot.forEach(doc => {
          if (doc.data().fcmToken) tokens.push(doc.data().fcmToken);
      });

      if (tokens.length === 0) return null;

      // 2. Broadcast High-Priority alert
      const payload = {
        notification: {
          title: "🔥 NEW ORDER ARRIVED! 🔥",
          body: `Order for ${orderData.totalAmount} BDT - Check dashboard now!`,
          sound: "default",
        },
        android: {
            priority: 'high',
            notification: {
                channelId: 'high_importance_channel', // Match the one I created in Flutter
                visibility: 'public', // Show on lock screen
                priority: 'max',
                clickAction: 'FLUTTER_NOTIFICATION_CLICK'
            }
        }
      };

      const response = await admin.messaging().sendEachForMulticast({ tokens, ...payload });
      console.log(`Sent ${response.successCount} staff notifications.`);
      return null;
    } catch (error) {
      console.error("Error sending staff notification:", error);
      return null;
    }
  });
