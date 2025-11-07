//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "../../../src/multi-sig-funds-distribution/MultiSigWallet.sol";

contract WithdrawRequestTest is Test {
    //////////////////////////////
    /////     Variables     /////
    ////////////////////////////
    MultiSigWallet multiSigWallet;
    address[] ownersList;
    address[] multiSigOwnersList;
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

        vm.deal(owner1, 10 ether);
        vm.deal(owner2, 10 ether);
        vm.deal(owner3, 10 ether);
        vm.deal(owner4, 10 ether);
        vm.deal(owner5, 10 ether);
        vm.deal(user1, 10 ether);

        ownersList = [owner1, owner2, owner3, owner4, owner5];
        multiSigWallet = new MultiSigWallet(ownersList);
    }


    /////////////////////////////////////////////
    ///////     Withdraw Request Tests     /////
    ///////////////////////////////////////////
    function testWithdrawRequest() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: AMOUNT}();

        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        uint256 transactionIndex = multiSigWallet.s_transactionIndex();
        MultiSigWallet.Transaction memory s_sampleTransaction = multiSigWallet.getATransaction(transactionIndex);

        assertEq(s_sampleTransaction.to, user1);
        assertEq(s_sampleTransaction.amount, AMOUNT);
        assertEq(s_sampleTransaction.txIndex, transactionIndex);
    }


    function testEmitWithdrawRequest() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: AMOUNT}();

        uint256 transactionIndex = multiSigWallet.s_transactionIndex();
        vm.prank(user1);
        vm.expectEmit(true, true, true, true);
        emit MultiSigWallet.submittedWithdrawals(user1, AMOUNT, transactionIndex);
        multiSigWallet.withdrawRequest(AMOUNT);

    }


    function testWithdrawRequestHasBeenAddedToThePoolOfTransactions() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: AMOUNT}();

        uint256 previousTotalTransactions = multiSigWallet.getAllTransactionsCount();

        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        uint256 currentTotalTransactions = multiSigWallet.getAllTransactionsCount();

        assertEq(currentTotalTransactions, previousTotalTransactions + 1);
    }


    function testRevertIfUserRequestsToWithdrawMoreThanTheAvailableAmount() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: AMOUNT}();

        vm.prank(user1);
        vm.expectRevert(MultiSigWallet.WithdrawALowerAmount.selector);
        multiSigWallet.withdrawRequest(DOUBLE_AMOUNT);
    }
}