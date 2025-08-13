// SPDX-License-Identifier: MIT

pragma solidity ^0.8.26;

contract Vote {

// first identity
    struct Voter {
        string name;
        uint age;
        uint voterId;
        Gender gender;// this is an enum
        uint voteCandidateId;
        address voterAddress;
    }

// second identity
    struct Candidate {
        string name;
        string party;
        uint age;
        Gender gender;
        uint candidateId;
        address candidateAddress;// candidate EOA: Externally owned account
        uint votes;
    }


    // third identity
    address public electionCommission;

    address public winner;

    uint nextVoterId = 1;
    uint nextCandidateId = 1;

    // voting period, time is +ve, hence the uint type.
    uint startTime;
    uint endTime;

    bool stopVoting;

// key is an integer and value is a struct, allows us to independently store, track and link the details.
    mapping(uint => Voter) voterDetails;
    mapping(uint => Candidate) candidateDetails;


    enum VotingStatus {NotStarted, InProgress, Ended}
    enum Gender {NotSpecified, Male, Female, Other}


    constructor() {
        electionCommission=msg.sender;
        // this is a global variable that gives the address of the user who deployed the contract
    }

 
    modifier isVotingOver() {
         // block.timestamp= the current time of the block, if it exceeds the endTime, voting stops
        require(block.timestamp<=endTime || stopVoting ,"Voting time period is over");
      _;
    }
    modifier isValidAge(uint _age){
        require(_age>=18,"not eligible for voting");     
        _;    
        
        }

    modifier onlyCommissioner() {
        // this ensures that the functions 
        // 0x787
        require(msg.sender==electionCommission, "Not Authorized");
        _;
    }

    function registerCandidate(
        string calldata _name,
        string calldata _party,
        uint _age,
        Gender _gender
    ) external {
        require(_age>=18,"You are too young");
        require(isCandidateNotRegistered(msg.sender),"Already registered");
        require(nextCandidateId<3,"Only 2 candidates are allowed");
        require(msg.sender!=electionCommission,"Election comission is not allowed to register");


// function is external, so it will be visible to the user

    candidateDetails[nextCandidateId]=Candidate(_name,_party,_age,_gender,nextCandidateId,msg.sender,0);
    // the candidate is registered with the nextCandidateId, which is 1, and the nextCandidateId is incremented to 2,3,4 etc.
    nextCandidateId++;


    } 


    function isCandidateNotRegistered(address _person) internal view returns (bool) {
        for (uint i=1;i<nextCandidateId; i++) 
        {
            if(candidateDetails[i].candidateAddress==_person){
                return false;

            }
            
        }
        return true;
           
    }


    function getCandidateList() public view returns (Candidate[] memory) {
        // public, since it is being used outside the contract, can also do external or private
        // declare an array of the struct type Candidate
        Candidate[] memory candidateList= new Candidate[](nextCandidateId-1);
        for(uint i=1;i<nextCandidateId;i++){
            candidateList[i-1]=candidateDetails[i]; 
        }
        return candidateList;
// we cannot simply return a 

       
    }


    function isVoterNotRegistered(address _person) internal view returns (bool) {
         for(uint i=1;i<nextVoterId;i++){
            if(voterDetails[i].voterAddress==_person){
                return false;
            }
            
        }
        return true;

         // internal, since it is only being used within the contract, can also do private.
    }


    function registerVoter(
        string calldata _name,
        uint _age,
        Gender _gender
    ) external {
        //   string name;
        // uint age;
        // uint voterId;
        // Gender gender;// this is an enum
        // uint voteCandidateId;
        // address voterAddress;
        require(_age>=18,"You are too young");
        require(isVoterNotRegistered(msg.sender),"Already registered");
        voterDetails[nextVoterId]=Voter(
            {
                    name:_name,
                    age:_age,
                    
                    voterId:nextVoterId,
                    
                    gender:_gender,
                    
                    voteCandidateId:0,
                    
                    voterAddress:msg.sender

            }
             );
        // 0 implies, not voting anyone.
        nextVoterId++; 



    }


    function getVoterList() public view returns (Voter[] memory) {
         Voter[] memory voterList= new Voter[](nextVoterId-1);
        for(uint i=1;i<nextVoterId;i++){
            voterList[i-1]=voterDetails[i]; 
        }
        return voterList;


   
    }


    function castVote(uint _voterId, uint _candidateId) external {
        require(voterDetails[_voterId].voterAddress==msg.sender,"Don't impersonate anyone");
        require(voterDetails[_voterId].voteCandidateId==0,"You can only vote once");
        require(block.timestamp<=endTime && stopVoting==false,"The time has ended for casting your vote.");
        voterDetails[_voterId].voteCandidateId=_candidateId; 
        candidateDetails[_candidateId].votes++;


    
    }


    function setVotingPeriod(uint _startTimeFromNow, uint _endTimeFromStart) external onlyCommissioner() {
        require(startTime==endTime && startTime==0,"Don't enter this value multiple times.");
        startTime=block.timestamp+_startTimeFromNow;
        endTime=startTime+ _endTimeFromStart;


   
    }

    // enum VotingStatus {NotStarted, InProgress, Ended}

    function getVotingStatus() public view returns (VotingStatus) {
        if(block.timestamp<startTime) return VotingStatus.NotStarted;
        else if(block.timestamp>endTime) return VotingStatus.Ended;
         return VotingStatus.InProgress;
   
    }


    function announceVotingResult() external  onlyCommissioner returns (address) {
        require(endTime>block.timestamp,"THe time period hasn't ended yet");
        uint max=0;
        
        for(uint i=1;i<nextCandidateId;i++){
            if(candidateDetails[i].votes>max){
                max=candidateDetails[i].votes;
                winner=candidateDetails[i].candidateAddress;


            }

        }
        return winner;
        
   
    }


    function emergencyStopVoting() public onlyCommissioner() {
       stopVoting=true;
    }
}