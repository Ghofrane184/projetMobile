import os
from flask import Flask, request, jsonify
from flask_cors import CORS
from google.cloud import aiplatform
from dotenv import load_dotenv

# Load .env variables (optional)
load_dotenv()

# Automatically detect JSON key in backend folder
KEY_PATH = os.path.join(os.path.dirname(__file__), "vertex-key.json")
if not os.path.exists(KEY_PATH):
    raise FileNotFoundError(f"Service account JSON key not found at {KEY_PATH}")
os.environ["GOOGLE_APPLICATION_CREDENTIALS"] = KEY_PATH
print("JSON key file exists?", os.path.exists(KEY_PATH))

# Project, location, and endpoint
PROJECT_ID = "smartfit-475815"
LOCATION = "us-central1"  # or "global" if supported
ENDPOINT_ID = "YOUR_ENDPOINT_ID"  # <-- Replace with your deployed endpoint ID

# Initialize Vertex AI
aiplatform.init(project=PROJECT_ID, location=LOCATION)

# Initialize endpoint
endpoint = aiplatform.Endpoint(ENDPOINT_ID)

# Flask app
app = Flask(__name__)
CORS(app)  # Enable CORS for Flutter

@app.route("/tryon", methods=["POST"])
def tryon():
    try:
        data = request.get_json(force=True)
        print("Received data:", data)

        # Get Base64 images from request
        person_b64 = data.get("personImage")
        product_b64 = data.get("productImage")

        if not person_b64 or not product_b64:
            return jsonify({"error": "personImage and productImage are required"}), 400

        # Remove possible data:image/png;base64, prefix
        person_b64 = person_b64.split(",")[-1]
        product_b64 = product_b64.split(",")[-1]

        # Prepare instances for prediction
        instances = [{
            "personImage": {"content": person_b64},
            "productImage": {"content": product_b64}
        }]

        # Call Vertex AI endpoint
        prediction = endpoint.predict(instances=instances)
        print("Prediction result:", prediction)

        return jsonify(prediction)

    except Exception as e:
        print("Error during prediction:", e)
        return jsonify({"error": str(e)}), 500

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080, debug=True)
