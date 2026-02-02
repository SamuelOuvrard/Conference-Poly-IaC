/**
 * Configuration file for Spin Wheel Contest Application
 * 
 * This file contains the API endpoint configuration that connects
 * the frontend to the AWS API Gateway backend.
 * 
 * SETUP INSTRUCTIONS:
 * 1. Deploy the Terraform infrastructure: terraform apply
 * 2. Copy the API Gateway URL from the Terraform output
 * 3. Replace the placeholder URL below with your actual API Gateway URL
 * 4. The URL should look like: https://xxxxxxxxxx.execute-api.us-east-1.amazonaws.com
 */

const config = {
    /**
     * Base URL for the API Gateway
     * This is the root endpoint for all API calls
     * 
     * IMPORTANT: Update this value after deploying with Terraform
     * Get the value by running: terraform output api_gateway_url
     */
    apiBaseUrl: 'https://pnmh2cktnj.execute-api.us-east-1.amazonaws.com',
    
    /**
     * API endpoints
     * These are appended to the apiBaseUrl for each operation
     */
    endpoints: {
        addName: '/names',           // POST - Add a new participant
        deleteName: '/names',         // DELETE - Remove a participant (append /{id})
        listNames: '/names',          // GET - List all participants
        uploadCSV: '/upload-csv'      // POST - Upload CSV file with multiple names
    },
    
    /**
     * Request configuration
     */
    requestConfig: {
        timeout: 30000,               // Request timeout in milliseconds (30 seconds)
        retryAttempts: 3,             // Number of retry attempts for failed requests
        retryDelay: 1000              // Initial delay between retries in milliseconds
    },
    
    /**
     * Application settings
     */
    settings: {
        maxNameLength: 100,           // Maximum length for participant names
        maxCSVSize: 1048576,          // Maximum CSV file size in bytes (1MB)
        maxCSVNames: 1000,            // Maximum number of names in a CSV file
        spinDuration: 3000,           // Spin animation duration in milliseconds
        spinRotations: 5              // Number of full rotations during spin
    }
};

// Export configuration for use in app.js
if (typeof module !== 'undefined' && module.exports) {
    module.exports = config;
}
