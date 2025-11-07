//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "../../../src/multi-sig-funds-distribution/MultiSigWallet.sol";

contract WithdrawTest is Test {
    //////////////////////////////
    /////     Variables     /////
    ////////////////////////////
    MultiSigWallet multiSigWallet;
    address[] ownersList;
    address[] public s_sampleOwnersList;

    uint256 constant AMOUNT = 1 ether;
    uint256 constant DOUBLE_AMOUNT = 2 ether;
    uint256 constant RANDOM_TRANSACTION_INDEX = 1000;
    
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
        vm.deal(owner3, 10 ether);
        vm.deal(owner4, 10 ether);
        vm.deal(owner5, 10 ether);
        vm.deal(user1, 10 ether);

        ownersList = [owner1, owner2, owner3, owner4, owner5];
        multiSigWallet = new MultiSigWallet(ownersList);
    }



    ///////////////////////////////////
    /////     Withdraw Tests     /////
    /////////////////////////////////
    function testWithdraw() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        uint256 previousUserBalance = user1.balance;
        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        uint256 transactionIndex = multiSigWallet.s_transactionIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveWithdraw(transactionIndex);
        }

        vm.prank(user1);
        multiSigWallet.withdraw(transactionIndex);
        uint256 currentUserBalance = user1.balance;

        assertEq(currentUserBalance, previousUserBalance + AMOUNT);
    }


    function testMultipleUsersWithdraw() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        vm.prank(owner2);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        uint256 previousUser1Balance = user1.balance;
        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);
        uint256 transactionIndex1 = multiSigWallet.s_transactionIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveWithdraw(transactionIndex1);
        }


        uint256 previousUser2Balance = user2.balance;
        vm.prank(user2);
        multiSigWallet.withdrawRequest(AMOUNT);
        uint256 transactionIndex2 = multiSigWallet.s_transactionIndex();


        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveWithdraw(transactionIndex2);
        }

        vm.prank(user1);
        multiSigWallet.withdraw(transactionIndex1);
        uint256 currentUser1Balance = user1.balance;

        vm.prank(user2);
        multiSigWallet.withdraw(transactionIndex2);
        uint256 currentUser2Balance = user2.balance;

        assertEq(currentUser1Balance, previousUser1Balance + AMOUNT);
        assertEq(currentUser2Balance, previousUser2Balance + AMOUNT);
    }


    function testEmitWithdraw() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        uint256 transactionIndex = multiSigWallet.s_transactionIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveWithdraw(transactionIndex);
        }

        vm.prank(user1);
        vm.expectEmit(true, true, false, true);
        emit MultiSigWallet.Withdrawals(user1, AMOUNT);
        multiSigWallet.withdraw(transactionIndex);
    }


    function testRevertIfTransactionIdIsInvalid() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        uint256 transactionIndex = multiSigWallet.s_transactionIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveWithdraw(transactionIndex);
        }

        vm.prank(user1);
        vm.expectRevert(MultiSigWallet.TransactionDoesNotExist.selector);
        multiSigWallet.withdraw(RANDOM_TRANSACTION_INDEX);
    }


    function testRevertIfAUserTriesToWithdrawForAnotherPerson() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();
        
        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        uint256 transactionIndex = multiSigWallet.s_transactionIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveWithdraw(transactionIndex);
        }

        vm.prank(user2);
        vm.expectRevert(MultiSigWallet.YouCanOnlyWithdrawYourTransactions.selector);
        multiSigWallet.withdraw(transactionIndex);
    }


    function testRevertIfTransactionHasLessThanFiveApprovals() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();
        
        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        uint256 transactionIndex = multiSigWallet.s_transactionIndex();

        s_sampleOwnersList = [owner1, owner2, owner3, owner4];

        for (uint256 i = 0; i < s_sampleOwnersList.length; i++) {
            vm.prank(s_sampleOwnersList[i]);
            multiSigWallet.approveWithdraw(transactionIndex);
        }

        vm.prank(user1);
        vm.expectRevert(MultiSigWallet.YouNeedMoreApprovals.selector);
        multiSigWallet.withdraw(transactionIndex);
    }


    function testRevertIfTransactionHasAlreadyBeenWithdrawn() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();
        
        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        uint256 transactionIndex = multiSigWallet.s_transactionIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveWithdraw(transactionIndex);
        }

        vm.prank(user1);
        multiSigWallet.withdraw(transactionIndex);

        vm.prank(user1);
        vm.expectRevert(MultiSigWallet.TransactionIsAlreadyExecuted.selector);
        multiSigWallet.withdraw(transactionIndex);
    }


    function testRevertIfWithdrawalAmountIsGreaterThanContractBalance() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: AMOUNT}();
        
        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);
        uint256 transactionIndex1 = multiSigWallet.s_transactionIndex();
        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveWithdraw(transactionIndex1);
        }
        
        vm.prank(user2);
        multiSigWallet.withdrawRequest(AMOUNT);
        uint256 transactionIndex2 = multiSigWallet.s_transactionIndex();
        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveWithdraw(transactionIndex2);
        }

        vm.prank(user1);
        multiSigWallet.withdraw(transactionIndex1);

        vm.prank(user2);
        vm.expectRevert(MultiSigWallet.WithdrawALowerAmount.selector);
        multiSigWallet.withdraw(transactionIndex2);
    }
}