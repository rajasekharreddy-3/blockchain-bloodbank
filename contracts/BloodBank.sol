pragma solidity ^0.8.0;

contract BloodBank {
    address public admin;
    uint public totalDonors;
    uint public totalPatients;
    uint public totalHospitals;
    uint public totalBloodDonated;

    address[] public donorAddresses;
    address[] public patientAddresses;

    // Expanded BloodType enum to include positive and negative Rh factors
    enum BloodType { A_POS, A_NEG, B_POS, B_NEG, AB_POS, AB_NEG, O_POS, O_NEG }

    struct Donor {
        string name;
        BloodType bloodType;
        bool isRegistered;
    }

    struct Patient {
        string name;
        BloodType bloodType;
        bool isRegistered;
    }

    struct Hospital {
        string name;
        address location;
        bool isRegistered;
    }

    struct Request {
        bool isResponded;
        BloodType bloodType;
        uint amount;
        bool response;
    }

    mapping(address => Donor) public donors;
    mapping(address => Patient) public patients;
    mapping(address => Hospital) public hospitals;
    mapping(address => bool) public allowedDonors;
    mapping(address => bool) public allowedPatients;
    mapping(address => bool) public bloodRequests; // This mapping seems unused in your current contract
    mapping(uint8 => uint) public bloodInventory; // Key is uint8, so it will map correctly to enum indices
    mapping(address => mapping(BloodType => uint)) public donorBalances;
    mapping(address => mapping(BloodType => Request[])) public patientRequests;
    mapping(address => Request[]) public patientResponses;

    event AdminLoggedIn(address admin);
    event DonorRegistered(address donor, string name, BloodType bloodType);
    event PatientRegistered(address patient, string name, BloodType bloodType);
    event HospitalRegistered(address hospital, string name, address location);
    event BloodDonated(address donor, BloodType bloodType, uint amount);
    event BloodRequested(address patient, Request request);
    event DonorPermissionGranted(address donor);
    event DonorPermissionRevoked(address donor);
    event PatientPermissionGranted(address patient);
    event PatientPermissionRevoked(address patient);
    event RequestResponded(address patient, bool response, BloodType bloodType, uint amount);

    modifier isAdmin() {
        require(msg.sender == admin, "Only the admin can perform this action");
        _;
    }

    modifier onlyAdminOrPatient() {
        require(msg.sender == admin || allowedPatients[msg.sender], "Permission denied");
        _;
    }

    constructor() {
        admin = msg.sender;
    }

    function adminLogin() public returns (bool) {
        emit AdminLoggedIn(msg.sender);
        return true;
    }

    function grantDonorPermission(address donorAddress) public isAdmin {
        require(!allowedDonors[donorAddress], "Donor already has permission");
        allowedDonors[donorAddress] = true;
        emit DonorPermissionGranted(donorAddress);
    }

    function revokeDonorPermission(address donorAddress) public isAdmin {
        require(allowedDonors[donorAddress], "Donor does not have permission");
        allowedDonors[donorAddress] = false;
        emit DonorPermissionRevoked(donorAddress);
    }

    function isDonorAllowed(address donorAddress) public view returns (bool) {
        return allowedDonors[donorAddress];
    }

    function grantPatientPermission(address patientAddress) public isAdmin {
        require(!allowedPatients[patientAddress], "Patient already has permission");
        allowedPatients[patientAddress] = true;
        emit PatientPermissionGranted(patientAddress);
    }

    function revokePatientPermission(address patientAddress) public isAdmin {
        require(allowedPatients[patientAddress], "Patient does not have permission");
        allowedPatients[patientAddress] = false;
        emit PatientPermissionRevoked(patientAddress);
    }

    function isPatientAllowed(address patientAddress) public view returns (bool) {
        return allowedPatients[patientAddress];
    }

    // Changed bloodType argument to take the new enum
    function addPatient(address patientAddress, string memory name, BloodType bloodType) public isAdmin {
        require(!patients[patientAddress].isRegistered, "Patient already registered");
        patients[patientAddress] = Patient(name, bloodType, true);
        totalPatients++;
        emit PatientRegistered(patientAddress, name, bloodType);
    }

    function addHospital(address hospitalAddress, string memory name, address location) public isAdmin {
        require(!hospitals[hospitalAddress].isRegistered, "Hospital already registered");
        hospitals[hospitalAddress] = Hospital(name, location, true);
        totalHospitals++;
        emit HospitalRegistered(hospitalAddress, name, location);
    }

    // Changed bloodType argument to take the new enum
    function registerAsDonor(string memory name, BloodType bloodType) public {
        donors[msg.sender] = Donor(name, bloodType, true);
        donorAddresses.push(msg.sender);
        totalDonors++;
        emit DonorRegistered(msg.sender, name, bloodType);
    }

    // Changed bloodType argument to take the new enum
    function registerAsPatient(string memory name, BloodType bloodType) public {
        patients[msg.sender] = Patient(name, bloodType, true);
        patientAddresses.push(msg.sender);
        totalPatients++;
        emit PatientRegistered(msg.sender, name, bloodType);
    }

    function locateHospitalToDonate(address hospitalAddress) public view returns (string memory name, address location) {
        require(hospitals[hospitalAddress].isRegistered, "Hospital not registered");
        return (hospitals[hospitalAddress].name, hospitals[hospitalAddress].location);
    }

    // Changed bloodType argument to take the new enum
    function donateBlood(BloodType bloodType, uint amount) public {
        require(donors[msg.sender].isRegistered, "Donor not registered");
        donorBalances[msg.sender][bloodType] += amount;
        totalBloodDonated += amount;
        bloodInventory[uint8(bloodType)] += amount; // uint8 cast remains compatible
        emit BloodDonated(msg.sender, bloodType, amount);
    }

    function getTotalBloodDonated() public view returns (uint) {
        return totalBloodDonated;
    }

    // Changed bloodType argument to take the new enum
    function getBloodInventory(BloodType bloodType) public view returns (uint) {
        return bloodInventory[uint8(bloodType)]; // uint8 cast remains compatible
    }

    // Changed bloodType argument to take the new enum
    function requestBlood(BloodType bloodType, uint amount) public {
        require(patients[msg.sender].isRegistered, "You need to register as a patient first");
        Request memory newRequest = Request({ isResponded: false, bloodType: bloodType, amount: amount, response: false });
        patientRequests[msg.sender][bloodType].push(newRequest);
        emit BloodRequested(msg.sender, newRequest);
    }

    // Changed bloodType argument to take the new enum
    function getPatientRequests(address patientAddress, BloodType bloodType) public view returns (Request[] memory) {
        return patientRequests[patientAddress][bloodType];
    }

    // Changed bloodType argument to take the new enum
    function respondToRequest(address patientAddress, BloodType bloodType, bool response) public {
        require(patients[patientAddress].isRegistered, "Patient not registered");
        require(patientRequests[patientAddress][bloodType].length > 0, "No blood donation request found");

        Request storage lastRequest = patientRequests[patientAddress][bloodType][patientRequests[patientAddress][bloodType].length - 1];

        lastRequest.isResponded = true;
        lastRequest.response = response;

        patientResponses[patientAddress].push(lastRequest);

        emit RequestResponded(patientAddress, response, lastRequest.bloodType, lastRequest.amount);
    }

    function getPatientResponses(address patientAddress) public view returns (Request[] memory) {
        return patientResponses[patientAddress];
    }

    function getRegisteredUsers() public view returns (address[] memory registeredDonors, address[] memory registeredPatients) {
        return (donorAddresses, patientAddresses);
    }
    // 🚨 NEW FUNCTION: Delete all patient requests (REAL BLOCKCHAIN DELETE)
function cancelMyAllRequests() public {
    require(patients[msg.sender].isRegistered, "Not registered");

    for(uint i=0;i<8;i++){
        delete patientRequests[msg.sender][BloodType(i)];
    }

    delete patientResponses[msg.sender];
}


}
