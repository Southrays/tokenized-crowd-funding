//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {ReentrancyGuard} from "../../lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";

/**
 * This is a contract that stores Eth from Tokenized Crowd Funding.
 * This contract must have minimum of 5 owners and a maximum
 of 7 owners.
 * In other for funds to be withdrawn from the contract, at
 least 5 of the owners have to approve the transaction.
 * Transactions are recorded.
 * @title Multi Signature Wallet
 * @author Southrays
 * @notice Multiple signers are required for a requests
 to be successful.
 */
contract MultiSigWallet is ReentrancyGuard {
    ///////////////////////////
    /////     Errors     /////
    /////////////////////////
    error MustBeOwner();
    error MustBeFunder();
    error InvalidOwner();
    error OwnerNotUnique();
    error NeedMoreOwners();
    error OwnersMustBeLessThanSeven();
    error ThisUserIsNotAnOwner();
    error ThisUserIsAlreadyAnOwner();
    error ThisRequestHasBeenCompleted();
    error OwnersMustBeUpTo5();
    error OwnersAreComplete();
    error YouNeedMoreApprovals();
    error YouHaveAlreadyApproved();
    error RequestHasAlreadyBeenSent();
    error YouNeedMoreEth();
    error TransactionDoesNotExist();
    error TransactionIsAlreadyExecuted();
    error WithdrawALowerAmount();
    error YouCanOnlyWithdrawYourTransactions();
    error TransactionFailed();


    //////////////////////////////////////
    /////     Type Declarations     /////
    ////////////////////////////////////
    struct Transaction {
        address to;
        uint256 amount;
        uint256 approvals;
        bool completed;
        uint256 txIndex;
    }


    struct OwnersRequests {
        address user;
        uint256 approvals;
        bool completed;
        uint256 requestIndex;
    }



    //////////////////////////////
    /////     Variables     /////
    ////////////////////////////
    uint256 public constant REQUIRED_APPROVALS = 5;
    uint256 public constant MAX_OWNERS = 7;

    address public s_funder;
    address[] public s_ownersList;
    mapping(address owner => bool validity) s_owners;

    OwnersRequests[] public s_addOwnersRequests;
    uint256 public s_addOwnerRequestIndex;
    OwnersRequests[] public s_removeOwnersRequests;
    uint256 public s_removeOwnerRequestIndex;

    mapping(uint256 requestIndex => mapping(address owner => bool completed)) s_addOwnerConfirmed;
    mapping(uint256 requestIndex => mapping(address owner => bool completed)) s_removeOwnerConfirmed;

    mapping(uint256 transaction => mapping(address user => bool completed)) s_isConfirmed;
    Transaction[] public s_transactions;
    uint256 public s_transactionIndex;



    ///////////////////////////
    /////     Events     /////
    /////////////////////////
    event Deposits(address indexed funder, uint256 amount);
    event Withdrawals(address indexed owner, uint256 amount);
    event Approvals(address indexed owner, uint256 txIndex);
    event submittedWithdrawals(address indexed user, uint256 amount, uint256 indexed txIndex);
    event approvedWithdrawals(address indexed user, uint256 amount, uint256 indexed txIndex);


    event addedOwner(address indexed user, uint256 requestIndex);
    event requestedAddOwners(address indexed user, uint256 requestIndex);
    event approvedAddOwners(address indexed owner, uint256 requestIndex);

    event removedOwner(address indexed user, uint256 requestIndex);
    event requestedRemoveOwners(address indexed user, uint256 requestIndex);
    event approvedRemoveOwners(address indexed owner, uint256 requestIndex);


    //////////////////////////////
    /////     Modifiers     /////
    ////////////////////////////
    modifier onlyOwners() {
        if (!s_owners[msg.sender]) revert MustBeOwner();
        _;
    }


    ////////////////////////////////
    /////     Constructor     /////
    //////////////////////////////
    constructor (address[] memory _owners) {
        if (_owners.length < REQUIRED_APPROVALS) revert NeedMoreOwners();
        if (_owners.length > MAX_OWNERS) revert OwnersMustBeLessThanSeven();

        for (uint i; i < _owners.length; i++) {
            if (_owners[i] == address(0)) revert InvalidOwner();
            if (s_owners[_owners[i]]) revert OwnerNotUnique();

            s_owners[_owners[i]] = true;
            s_ownersList.push(_owners[i]);
        }

        s_transactionIndex = 0;
        s_addOwnerRequestIndex = 0;
        s_removeOwnerRequestIndex = 0;
    }


    ////////////////////////////
    /////     Receive     /////
    //////////////////////////
    receive() external payable virtual{
        fund();
    }


    ////////////////////////////
    /////     Fallback     /////
    //////////////////////////
    fallback() external payable virtual{
        fund();
    }


    /////////////////////////////////////
    /////     Public Functions     /////
    ///////////////////////////////////
    /**
     * This is the function that allows owners to add Eth.
     * After Eth is added, the transaction is recorded.
     */
    function fund() public payable virtual {
        if (msg.value == 0) revert YouNeedMoreEth();
        emit Deposits(msg.sender, msg.value);
    }



    ///////////////////////////////////////
    /////     External Functions     /////
    /////////////////////////////////////
    /**
     * This is the function that allows users to make withdrawal
     requests.
     * It ensures that the user is not requesting to withdraw more
     than what is available.
     * If conditions are met, it then adds the withdrawal request
     to the pool of withdrawal requests waiting on approval.
     * @param amount The amount the user wishes to withdraw.
     */
    function withdrawRequest(uint256 amount) external nonReentrant {
        if (amount > address(this).balance) revert WithdrawALowerAmount();

        uint256 transactionIndex = s_transactions.length;
        Transaction memory transaction = Transaction(msg.sender, amount, 0, false, transactionIndex);

        s_transactions.push(transaction);
        emit submittedWithdrawals(msg.sender, amount, transactionIndex);
        s_transactionIndex = transactionIndex;
    }

    /**
     * This is the function that approves withdrawal requests.
     * This function can only be called by the owners of the
     contract.
     * If a withdrawal request is approved by 5 owners, it is
     then valid for the user who made the request to be able
     to withdraw. 
     * @param txIndex The index of the exact withrawal request
       from the list of requested withdrawals.
     */
    function approveWithdraw(uint256 txIndex) external onlyOwners returns (bool) {
        if (txIndex >= s_transactions.length) revert TransactionDoesNotExist();
        Transaction storage transaction = s_transactions[txIndex];
        if (transaction.completed) revert TransactionIsAlreadyExecuted();
        if (s_isConfirmed[txIndex][msg.sender]) revert YouHaveAlreadyApproved();

        s_isConfirmed[txIndex][msg.sender] = true;
        s_transactions[txIndex].approvals += 1;
        emit Approvals(msg.sender, txIndex);
        if (s_transactions[txIndex].approvals >= REQUIRED_APPROVALS) {
            emit approvedWithdrawals(transaction.to, transaction.amount, transaction.txIndex);
        }
        return s_isConfirmed[txIndex][msg.sender];
    }

    /**
     * This is the function that allows withdrawal of funds for
     users who have submitted a withdrawal request and have the
     sufficient amount of approvals (5).
     * If the withdrawal is successful, the transaction is then
     recorded.
     * @param txIndex The index of the exact withrawal request
     from the list of requested withdrawals.
     */
    function withdraw(uint256 txIndex) external nonReentrant returns (bool) {
        if (txIndex >= s_transactions.length) revert TransactionDoesNotExist();
        Transaction storage transaction = s_transactions[txIndex];
        if (transaction.to != msg.sender) revert YouCanOnlyWithdrawYourTransactions();
        if (transaction.amount > address(this).balance) revert WithdrawALowerAmount();
        if (transaction.approvals < REQUIRED_APPROVALS) revert YouNeedMoreApprovals();
        if (transaction.completed) revert TransactionIsAlreadyExecuted();
        s_transactions[txIndex].completed = true;
        (bool success,) = payable(transaction.to).call{value: transaction.amount} ("");
        if (!success) {
            s_transactions[txIndex].completed = false;
            revert TransactionFailed();
        }
        emit Withdrawals(msg.sender, transaction.amount);
        return success;
    }





    /**
     * This functions can only be called by owners.
     * This function allows owners to request the addition of an
     user to become one of the owners.
     * @param user This is the address of the user who is being
       requested to be added to be one of the owners.
     */
    function requestAddOwner(address user) external onlyOwners {
        if (s_ownersList.length >= MAX_OWNERS) revert OwnersAreComplete();
        
        for (uint256 i; i < s_addOwnersRequests.length; i++) {
            if (user == s_addOwnersRequests[i].user) {
                revert RequestHasAlreadyBeenSent();
            }
        }

        for (uint256 i; i < s_ownersList.length; i++) {
            if (user == s_ownersList[i]) revert ThisUserIsAlreadyAnOwner();
        }

        uint256 requestIndex = s_addOwnersRequests.length;
        OwnersRequests memory addOwnersRequests = OwnersRequests(user, 0, false, requestIndex);
        s_addOwnersRequests.push(addOwnersRequests); 
        emit requestedAddOwners(user, requestIndex);
        s_addOwnerRequestIndex = requestIndex;
    }

    /**
     * This functions can only be called by owners.
     * This function helps owners to approve the addition of a new owner.
     * @param requestIndex This is the index of the particular request to
     add an owner.
     */
    function approveAddOwner(uint256 requestIndex) external onlyOwners {
        if (s_ownersList.length >= MAX_OWNERS) revert OwnersAreComplete();
        if (s_addOwnerConfirmed[requestIndex][msg.sender]) revert YouHaveAlreadyApproved();

        s_addOwnerConfirmed[requestIndex][msg.sender] = true;
        s_addOwnersRequests[requestIndex].approvals += 1;
        emit approvedAddOwners(msg.sender, requestIndex);
    }

    /**
     * This functions can only be called by owners.
     * This function allows owners to add a new user who has up to 5
     approvals of being added as an owner.
     * @param requestIndex This is the index of the particular request to
     remove an owner.
     */
    function addOwner(uint256 requestIndex) external onlyOwners {
        OwnersRequests storage addOwnerRequest = s_addOwnersRequests[requestIndex];
        if (s_ownersList.length >= MAX_OWNERS) revert OwnersAreComplete();
        if (addOwnerRequest.approvals < REQUIRED_APPROVALS) revert YouNeedMoreApprovals();
        if (addOwnerRequest.completed) revert ThisRequestHasBeenCompleted();
        addOwnerRequest.completed = true;
        s_ownersList.push(addOwnerRequest.user);
        s_owners[addOwnerRequest.user] = true;
        emit addedOwner(addOwnerRequest.user, requestIndex);
    }




    /**
     * This functions can only be called by owners.
     * This function allows owners to request the removal of an
     existing owner.
     * @param owner This is the address of the owner who is being
     requested to be removed from being an owner.
     */
    function requestRemoveOwner(address owner) external onlyOwners {
        if ((s_ownersList.length - 1) < REQUIRED_APPROVALS) revert OwnersMustBeUpTo5();

        bool isOwner = false;
        for (uint i; i < s_ownersList.length; i++) {
            if (owner == s_ownersList[i]) {
                isOwner = true;
            }
        }
        if (!isOwner) revert ThisUserIsNotAnOwner();

        for (uint256 i; i < s_removeOwnersRequests.length; i++) {
            if (owner == s_removeOwnersRequests[i].user) {
                revert RequestHasAlreadyBeenSent();
            }
        }

        uint256 requestIndex = s_removeOwnersRequests.length;
        OwnersRequests memory removeOwnersRequests = OwnersRequests(owner, 0, false, requestIndex);
        s_removeOwnersRequests.push(removeOwnersRequests);
        s_removeOwnerRequestIndex = requestIndex;
        emit requestedRemoveOwners(owner, requestIndex);
    }
    
    /**
     * This functions can only be called by owners.
     * This function allows owners to approve the removal of an existing owner.
     * @param requestIndex This is the index of the particular request to
     remove an owner.
     */
    function approveRemoveOwner(uint256 requestIndex) external onlyOwners {
        if ((s_ownersList.length - 1) < REQUIRED_APPROVALS) revert OwnersMustBeUpTo5();
        if (s_removeOwnerConfirmed[requestIndex][msg.sender]) revert YouHaveAlreadyApproved();

        s_removeOwnerConfirmed[requestIndex][msg.sender] = true;
        s_removeOwnersRequests[requestIndex].approvals += 1;
        emit approvedRemoveOwners(msg.sender, requestIndex);
    }

    /**
     * This functions can only be called by owners.
     * This function allows owners to remove an existing owner who
     has up to 5 approvals of being removed from being an owner.
     * @param requestIndex This is the index of the particular request to
       remove an owner.
     */
    function removeOwner(uint256 requestIndex) external onlyOwners {
        OwnersRequests storage removeOwnerRequest = s_removeOwnersRequests[requestIndex];
        if (removeOwnerRequest.completed) revert ThisRequestHasBeenCompleted();
        if (removeOwnerRequest.approvals < REQUIRED_APPROVALS) revert YouNeedMoreApprovals();
        if ((s_ownersList.length - 1) < REQUIRED_APPROVALS) revert OwnersMustBeUpTo5();

        uint256 ownerIndex;
        bool isOwner = false;

        for (uint256 i; i < s_ownersList.length; i++) {
            if (s_ownersList[i] == removeOwnerRequest.user) {
                ownerIndex = i;
                isOwner = true;
                break;
            }
        }

        if (!isOwner) revert ThisUserIsNotAnOwner();

        removeOwnerRequest.completed = true;
        s_ownersList[ownerIndex] = s_ownersList[s_ownersList.length - 1];
        s_ownersList.pop();
        s_owners[removeOwnerRequest.user] = false;
        emit removedOwner(removeOwnerRequest.user, requestIndex);
    }




    ///////////////////////////////////
    /////     View Functions     /////
    /////////////////////////////////
    /**
     * This Function returns the total number of transactions that have
     been in the transaction pool.
     */
    function getAllTransactionsCount() external view returns (uint256) {
      return s_transactions.length;
    }

    /**
     * This Function gets the list of all pending withdrawal requests
     */
    function allPendingTransactions() external view returns(Transaction[] memory pendingTransactions) {
        uint256 count;
        for (uint i; i < s_transactions.length; i++) {
            if (!s_transactions[i].completed) count++;
        }
        pendingTransactions = new Transaction[](count);
        uint256 index;
        for (uint i; i < s_transactions.length; i++) {
            if (!s_transactions[i].completed) {
                pendingTransactions[index] = s_transactions[i];
                index++;
            }
        }
    }


    /**
     * This function shows users the details of a particular
     transaction.
     * @param txIndex The index of the exact transaction.
     */
    function getATransaction(uint256 txIndex) external view returns (Transaction memory) {
        return s_transactions[txIndex];
    }

    /**
     * This function allows the user to see the approval progress
     of their withdrawal request.
     * @param txIndex The index of the exact withrawal request
       from the list of requested withdrawals.
     */
    function viewTransactionApprovals(uint256 txIndex) external view returns (uint256) {
        return s_transactions[txIndex].approvals;
    }

    /**
     * This function checks if an owner has approved a particular
     transaction.
     * @param owner address of the owner who's approval is being checked.
     * @param txIndex The index of the exact transaction.
     */
    function approvedBy(address owner, uint256 txIndex) external view returns (bool) {
        return s_isConfirmed[txIndex][owner];
    }

    /**
     * This function shows users which of the owners have approved
     of a particular transaction.
     * @param txIndex The index of the exact transaction.
     */
    function getTransactionApprovers(uint256 txIndex) external view returns (address[] memory) {
        uint256 count;
        for (uint i; i < s_ownersList.length; i++) {
            address owner = s_ownersList[i];
            if (s_isConfirmed[txIndex][owner]) {
                count++;
            }
        }

        address[] memory transactionApprovers = new address[](count);
        uint256 index;
        for (uint i; i < s_ownersList.length; i++) {
            address owner = s_ownersList[i];
            if (s_isConfirmed[txIndex][owner]) {
               transactionApprovers[index] = owner;
               index++;
            }
        }
        return transactionApprovers;
    }




    /**
     * This function checks if an owner removal was approved by a particular
     transaction.
     * @param owner address of the owner who's approval is being checked.
     * @param txIndex The index of the exact transaction.
     */
    function removalApprovedBy(address owner, uint256 txIndex) external view returns (bool) {
        return s_removeOwnerConfirmed[txIndex][owner];
    }

    /**
     * This function checks if an owner has approved a particular
     transaction.
     * @param owner address of the owner who's approval is being checked.
     * @param txIndex The index of the exact transaction.
     */
    function addOwnerApprovedBy(address owner, uint256 txIndex) external view returns (bool) {
        return s_addOwnerConfirmed[txIndex][owner];
    }




    /**
     * This function shows users the user is an owner.
     * @param user This is the address of tbeing check
     */
    function checkIfOwner(address user) external view returns (bool) {
        return s_owners[user];
    }

    /**
     * This function shows users the list of all valid owners
     */
    function getOwners() external view returns (address[] memory) {
        return s_ownersList;
    } 

    /**
     * This function shows users the details of an add Owner request
     * @param requestIndex This is the index of the request.
     */
    function getAddOwnerRequest(uint256 requestIndex) external view returns (OwnersRequests memory) {
        return s_addOwnersRequests[requestIndex];
    }


    /**
     * This function shows users the details of a remove Owner request.
     * @param requestIndex This is the index of the request.
     */
    function getRemoveOwnerRequest(uint256 requestIndex) external view returns (OwnersRequests memory) {
        return s_removeOwnersRequests[requestIndex];
    }
}