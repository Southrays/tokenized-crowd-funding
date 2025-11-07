//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "../../../src/multi-sig-funds-distribution/MultiSigWallet.sol";

contract TransactionViewFunctions is Test {
    //////////////////////////////
    /////     Variables     /////
    ////////////////////////////
    MultiSigWallet multiSigWallet;
    address[] ownersList;

    uint256 constant AMOUNT = 1 ether;
    uint256 constant DOUBLE_AMOUNT = 2 ether;
    
    address owner1;
    address owner2;
    address owner3;
    address owner4;
    address owner5;
    address user1;
    address user2;



    ////////////////////////////////
    /////     SetUp Tests     /////
    //////////////////////////////
    function setUp() public {
        owner1 = makeAddr("owner1");
        owner2 = makeAddr("owner2");
        owner3 = makeAddr("owner3");
        owner4 = makeAddr("owner4");
        owner5 = makeAddr("owner5");

        user1 = makeAddr("user1");
        user2 = makeAddr("user2");

        vm.deal(owner1, 10 ether);
        vm.deal(owner2, 10 ether);

        ownersList = [owner1, owner2, owner3, owner4, owner5];
        multiSigWallet = new MultiSigWallet(ownersList);
    }



    ////////////////////////////////////////////////
    /////     Get Transaction Count Tests     /////
    //////////////////////////////////////////////
    function testGetTransactionCount() public {
        uint256 previousTransactionCount = multiSigWallet.getAllTransactionsCount();

        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        uint256 currentTransactionCount = multiSigWallet.getAllTransactionsCount();

        assertEq(currentTransactionCount, previousTransactionCount + 1);
    }


    ////////////////////////////////////////////
    /////     Get A Transaction Tests     /////
    //////////////////////////////////////////
    function testGetATransaction() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        uint256 transactionIndex = multiSigWallet.s_transactionIndex();
        MultiSigWallet.Transaction memory transaction = multiSigWallet.getATransaction(transactionIndex);

        assertEq(transaction.to, user1);
        assertEq(transaction.amount, AMOUNT);
    }


    //////////////////////////////////////////////////
    /////     All Pending Transactions Test     /////
    ////////////////////////////////////////////////
    function testAllPendingTransactions() public {
        //Owner1 funds the contract
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        //User1 makes a withdraw request and withdraws.
        //This completes user1 transaction so it is no longer pending.
        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);
        uint256 transactionIndex1 = multiSigWallet.s_transactionIndex();
        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveWithdraw(transactionIndex1);
        }
        vm.prank(user1);
        multiSigWallet.withdraw(transactionIndex1);

        //User2 makes a withdraw request but does not withdraw.
        //This does not complete the transaction, so it should be pending.
        vm.prank(user2);
        multiSigWallet.withdrawRequest(AMOUNT);

        MultiSigWallet.Transaction[] memory AllPendingTransactions = multiSigWallet.allPendingTransactions();

        assertEq(AllPendingTransactions.length, 1);
    }
    

    ///////////////////////////////////////////////
    /////     View Transaction Approvals     /////
    /////////////////////////////////////////////
    function testViewTransactionApprovals() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);
        uint256 transactionIndex = multiSigWallet.s_transactionIndex();

        uint256 previousTransactionApprovals = multiSigWallet.viewTransactionApprovals(transactionIndex);

        //Owner1 and Owner2 approve the transaction
        vm.prank(owner1);
        multiSigWallet.approveWithdraw(transactionIndex);
        vm.prank(owner2);
        multiSigWallet.approveWithdraw(transactionIndex);

        uint256 currentTransactionApprovals = multiSigWallet.viewTransactionApprovals(transactionIndex);

        assertEq(currentTransactionApprovals, previousTransactionApprovals + 2);
    }


    //////////////////////////////////////
    /////     Approved By Tests     /////
    ////////////////////////////////////
    function testApproveBy() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);
        uint256 transactionIndex = multiSigWallet.s_transactionIndex();

        //Owner1 and Owner2 approve the transaction
        vm.prank(owner1);
        multiSigWallet.approveWithdraw(transactionIndex);
        vm.prank(owner2);
        multiSigWallet.approveWithdraw(transactionIndex);

        bool owner1Approved = multiSigWallet.approvedBy(owner1, transactionIndex);
        bool owner2Approved = multiSigWallet.approvedBy(owner1, transactionIndex);

        assertTrue(owner1Approved);
        assertTrue(owner2Approved);
    }


    ///////////////////////////////////////////////////
    /////     Get Transaction Approvers Test     /////
    /////////////////////////////////////////////////
    function testGetTransactionApprovers() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);
        uint256 transactionIndex = multiSigWallet.s_transactionIndex();

        //Owner1 and Owner2 approve the transaction
        vm.prank(owner1);
        multiSigWallet.approveWithdraw(transactionIndex);
        vm.prank(owner2);
        multiSigWallet.approveWithdraw(transactionIndex);

        address[] memory transactionApprovers = multiSigWallet.getTransactionApprovers(transactionIndex);

        assertEq(transactionApprovers[0], owner1);
        assertEq(transactionApprovers[1], owner2);
    }
}