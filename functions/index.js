/**
 * Import function triggers from their respective submodules:
 *
 * const {onCall} = require("firebase-functions/v2/https");
 * const {onDocumentWritten} = require("firebase-functions/v2/firestore");
 *
 * See a full list of supported triggers at https://firebase.google.com/docs/functions
 */

const {onRequest} = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");

// Create and deploy your first functions
// https://firebase.google.com/docs/functions/get-started

// exports.helloWorld = onRequest((request, response) => {
//   logger.info("Hello logs!", {structuredData: true});
//   response.send("Hello from Firebase!");
// });
const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

exports.onTrackingDelete = functions.firestore
  .document('tracking/{trackingId}')
  .onDelete(async (snap, context) => {
    const data = snap.data();
    if (!data) return null;

    const studentId = data.studentId;
    const points = data.pointsEarned || 0;
    const distance = data.distance || 0;
    const duration = data.duration || 0;
    const calories = data.caloriesBurned || 0;
    const type = data.type || 'Tracking';
    const createdAt = data.createdAt;

    // 1. Subtract points from user
    const userQuery = await admin.firestore().collection('users').where('studentId', '==', studentId).get();
    if (!userQuery.empty) {
      const userDoc = userQuery.docs[0];
      await userDoc.ref.update({
        points: admin.firestore.FieldValue.increment(-points)
      });

      // 2. Remove points history entry
      const desc = `Completed ${type} tracking`;
      const historyQuery = await admin.firestore().collection('points_history')
        .where('userId', '==', userDoc.id)
        .where('description', '==', desc)
        .where('points', '==', points)
        .where('createdAt', '==', createdAt)
        .get();
      for (const doc of historyQuery.docs) {
        await doc.ref.delete();
      }
    }

    // 3. Update fitness stats
    const statsRef = admin.firestore().collection('fitness_stats').doc(studentId);
    await admin.firestore().runTransaction(async (transaction) => {
      const statsDoc = await transaction.get(statsRef);
      if (statsDoc.exists) {
        transaction.update(statsRef, {
          totalTracking: admin.firestore.FieldValue.increment(-1),
          totalDistance: admin.firestore.FieldValue.increment(-distance),
          totalDuration: admin.firestore.FieldValue.increment(-duration),
          totalCaloriesBurned: admin.firestore.FieldValue.increment(-calories),
          totalPointsEarned: admin.firestore.FieldValue.increment(-points),
        });
      }
    });

    return null;
  });