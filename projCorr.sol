// SPDX-License-Identifier: MIT

pragma solidity ^0.8.26;

contract Vote {
    struct Voter {
        string name;
        uint age;
        uint voterId;
        Gender gender;
        uint voteCandidateId;
        address voterAddress;
    }

    struct Candidate {
        string name;
        string party;
        uint age;
        Gender gender;
        uint candidateId;
        address candidateAddress;
        uint votes;
    }

    address public electionCommission;
    address public winner;
    uint nextVoterId = 1;
    uint nextCandidateId = 1;
    uint startTime;
    uint endTime;
    bool stopVoting;

    mapping(uint => Voter) voterDetails;
    mapping(uint => Candidate) candidateDetails;

    enum VotingStatus {NotStarted, InProgress, Ended}
    enum Gender {NotSpecified, Male, Female, Other}

    event VoterRegistered(uint voterId, string name);
    event CandidateRegistered(uint candidateId, string name);
    event VoteCast(uint voterId, uint candidateId);
    event VotingResultAnnounced(address winner);
    event VotingStopped();

    constructor() {
        electionCommission = msg.sender;
    }

    modifier isVotingOver() {
        require(block.timestamp <= endTime || stopVoting, "Voting time period is over");
        _;
    }

    modifier isValidAge(uint _age) {
        require(_age >= 18, "Not eligible for voting");
        _;
    }

    modifier onlyCommissioner() {
        require(msg.sender == electionCommission, "Not Authorized");
        _;
    }

    function registerCandidate(
        string calldata _name,
        string calldata _party,
        uint _age,
        Gender _gender
    ) external isValidAge(_age) {
        require(isCandidateNotRegistered(msg.sender), "Already registered");
        require(nextCandidateId < 3, "Only 2 candidates are allowed");
        require(msg.sender != electionCommission, "Election commission cannot register");

        candidateDetails[nextCandidateId] = Candidate(_name, _party, _age, _gender, nextCandidateId, msg.sender, 0);
        emit CandidateRegistered(nextCandidateId, _name);
        nextCandidateId++;
    }

    function isCandidateNotRegistered(address _person) internal view returns (bool) {
        for (uint i = 1; i < nextCandidateId; i++) {
            if (candidateDetails[i].candidateAddress == _person) {
                return false;
            }
        }
        return true;
    }

    function getCandidateList() public view returns (Candidate[] memory) {
        Candidate[] memory candidateList = new Candidate[](nextCandidateId - 1);
        for (uint i = 1; i < nextCandidateId; i++) {
            candidateList[i - 1] = candidateDetails[i]; 
        }
        return candidateList;
    }

    function isVoterNotRegistered(address _person) internal view returns (bool) {
        for (uint i = 1; i < nextVoterId; i++) {
            if (voterDetails[i].voterAddress == _person) {
                return false;
            }
        }
        return true;
    }

    function registerVoter(
        string calldata _name,
        uint _age,
        Gender _gender
    ) external isValidAge(_age) {
        require(isVoterNotRegistered(msg.sender), "Already registered");
        voterDetails[nextVoterId] = Voter({
            name: _name,
            age: _age,
            voterId: nextVoterId,
            gender: _gender,
            voteCandidateId: 0,
            voterAddress: msg.sender
        });
        emit VoterRegistered(nextVoterId, _name);
        nextVoterId++;
    }

    function getVoterList() public view returns (Voter[] memory) {
        Voter[] memory voterList = new Voter[](nextVoterId - 1);
        for (uint i = 1; i < nextVoterId; i++) {
            voterList[i - 1] = voterDetails[i]; 
        }
        return voterList;
    }

    function castVote(uint _voterId, uint _candidateId) external isVotingOver {
        require(voterDetails[_voterId].voterAddress == msg.sender, "Don't impersonate anyone");
        require(voterDetails[_voterId].voteCandidateId == 0, "You can only vote once");
        require(block.timestamp <= endTime && !stopVoting, "The time has ended for casting your vote.");
        voterDetails[_voterId].voteCandidateId = _candidateId; 
        candidateDetails[_candidateId].votes++;
        emit VoteCast(_voterId, _candidateId);
    }

    function setVotingPeriod(uint _startTimeFromNow, uint _endTimeFromStart) external onlyCommissioner {
        require(startTime == endTime && startTime == 0, "Don't enter this value multiple times.");
        startTime = block.timestamp + _startTimeFromNow;
        endTime = startTime + _endTimeFromStart;
    }

    function getVotingStatus() public view returns (VotingStatus) {
        if (block.timestamp < startTime) return VotingStatus.NotStarted;
        else if (block.timestamp > endTime) return VotingStatus.Ended;
        return VotingStatus.InProgress;
    }

    function announceVotingResult() external onlyCommissioner {
        require(endTime <= block.timestamp, "The time period hasn't ended yet");
        uint maxVotes = 0;
        for (uint i = 1; i < nextCandidateId; i++) {
            if (candidateDetails[i].votes > maxVotes) {
                maxVotes = candidateDetails[i].votes;
                winner = candidateDetails[i].candidateAddress;
            }
        }
        emit VotingResultAnnounced(winner);
    }

    function emergencyStopVoting() public onlyCommissioner {
        stopVoting = true;
        emit VotingStopped();
    }
}
