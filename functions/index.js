const { onDocumentCreated } = require("firebase-functions/v2/firestore");

exports.onTicketCreated = onDocumentCreated("tickets/{ticketId}", (event) => {
  console.log("Nouveau ticket :", event.params.ticketId);
});