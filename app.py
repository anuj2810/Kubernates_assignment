from flask import Flask, request, jsonify
from pymongo import MongoClient
from datetime import datetime
import os
import logging

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = Flask(__name__)

# MongoDB Configuration from environment variables
MONGO_USERNAME = os.getenv('MONGO_USERNAME', '')
MONGO_PASSWORD = os.getenv('MONGO_PASSWORD', '')
MONGO_HOST = os.getenv('MONGO_HOST', 'localhost')
MONGO_PORT = os.getenv('MONGO_PORT', '27017')
MONGO_DATABASE = os.getenv('MONGO_DATABASE', 'flaskdb')
MONGO_COLLECTION = os.getenv('MONGO_COLLECTION', 'records')

# Construct MongoDB URI
if MONGO_USERNAME and MONGO_PASSWORD:
    # With authentication
    MONGO_URI = f"mongodb://{MONGO_USERNAME}:{MONGO_PASSWORD}@{MONGO_HOST}:{MONGO_PORT}/{MONGO_DATABASE}?authSource=admin"
else:
    # Without authentication (for local development)
    MONGO_URI = f"mongodb://{MONGO_HOST}:{MONGO_PORT}/"

# Initialize MongoDB client
try:
    client = MongoClient(MONGO_URI)
    db = client[MONGO_DATABASE]
    collection = db[MONGO_COLLECTION]
    # Test connection
    client.admin.command('ping')
    logger.info(f"Successfully connected to MongoDB at {MONGO_URI}")
except Exception as e:
    logger.error(f"Failed to connect to MongoDB: {e}")
    client = None
    db = None
    collection = None


@app.route('/', methods=['GET'])
def home():
    current_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    return f"Welcome to the Flask app! The current time is: {current_time}"


@app.route('/health', methods=['GET'])
def health():
    try:
        if client is not None:
            # Verify MongoDB connection
            client.admin.command('ping')
            return jsonify({
                "status": "healthy",
                "database": "connected",
                "timestamp": datetime.now().isoformat()
            }), 200
        else:
            return jsonify({
                "status": "unhealthy",
                "database": "disconnected",
                "timestamp": datetime.now().isoformat()
            }), 503
    except Exception as e:
        logger.error(f"Health check failed: {e}")
        return jsonify({
            "status": "unhealthy",
            "error": str(e),
            "timestamp": datetime.now().isoformat()
        }), 503


@app.route('/data', methods=['POST'])
def insert_data():
    if collection is None:
        return jsonify({"error": "Database connection not available"}), 503
    
    try:
        data = request.get_json()
        
        if not data:
            return jsonify({"error": "No JSON data provided"}), 400
        
        # Add timestamp to the document
        data['created_at'] = datetime.now().isoformat()
        
        # Insert into MongoDB
        result = collection.insert_one(data)
        
        logger.info(f"Document inserted with ID: {result.inserted_id}")
        
        return jsonify({
            "message": "Data inserted successfully",
            "id": str(result.inserted_id),
            "timestamp": data['created_at']
        }), 201
        
    except Exception as e:
        logger.error(f"Error inserting data: {e}")
        return jsonify({"error": str(e)}), 500


@app.route('/data', methods=['GET'])
def get_data():
    if collection is None:
        return jsonify({"error": "Database connection not available"}), 503
    
    try:
        # Fetch all documents, excluding _id field
        documents = list(collection.find({}, {'_id': 0}))
        
        return jsonify({
            "count": len(documents),
            "data": documents
        }), 200
        
    except Exception as e:
        logger.error(f"Error fetching data: {e}")
        return jsonify({"error": str(e)}), 500


if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=False)
