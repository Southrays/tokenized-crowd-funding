//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "../../../src/multi-sig-funds-distribution/MultiSigWallet.sol";

contract ApproveWithdrawTest is Test {
    //////////////////////////////
    /////     Variables     /////
    ////////////////////////////
    MultiSigWallet multiSigWallet;
    address[] ownersList;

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
        vm.deal(user1, 10 ether);

        ownersList = [owner1, owner2, owner3, owner4, owner5];
        multiSigWallet = new MultiSigWallet(ownersList);
    }



    /////////////////////////////////////////////
    ///////     Approve Withdraw Tests     /////
    ///////////////////////////////////////////
    function testApproveWithdraw() public {
        uint256 _expectedApprovals = 1;
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        uint256 transactionIndex = multiSigWallet.s_transactionIndex();

        vm.prank(owner1);
        multiSigWallet.approveWithdraw(transactionIndex);

        MultiSigWallet.Transaction memory s_sampleTransaction = multiSigWallet.getATransaction(transactionIndex);
        uint256 approvals = s_sampleTransaction.approvals;

        assertEq(approvals, _expectedApprovals);
    }


    function testApproveWithdrawUpdatesStates() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        uint256 transactionIndex = multiSigWallet.s_transactionIndex();

        vm.prank(owner1);
        multiSigWallet.approveWithdraw(transactionIndex);
        
        bool isApproved = multiSigWallet.approvedBy(owner1, transactionIndex);
        assertTrue(isApproved);
    }


    function testRevertIfTransactionDoesNotExist() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.TransactionDoesNotExist.selector);
        multiSigWallet.approveWithdraw(RANDOM_TRANSACTION_INDEX);
    }


    function testEmitApprovals() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        uint256 transactionIndex = multiSigWallet.s_transactionIndex();

        for (uint256 i = 0; i < multiSigWallet.REQUIRED_APPROVALS() - 1; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveWithdraw(transactionIndex);
        }

        vm.prank(owner5);
        vm.expectEmit(true, true, true, true);
        emit MultiSigWallet.approvedWithdrawals(user1, AMOUNT, transactionIndex);
        multiSigWallet.approveWithdraw(transactionIndex);
    }

    function testRevertIfTransactionHasAlreadyBeenExecuted() public {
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

        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.TransactionIsAlreadyExecuted.selector);
        multiSigWallet.approveWithdraw(transactionIndex);
    }


    function testRevertIfOwnerHasAlreadyApproved() public {
        vm.prank(owner1);
        multiSigWallet.fund{value: DOUBLE_AMOUNT}();

        vm.prank(user1);
        multiSigWallet.withdrawRequest(AMOUNT);

        uint256 transactionIndex = multiSigWallet.s_transactionIndex();

        vm.prank(owner1);
        multiSigWallet.approveWithdraw(transactionIndex);

        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.YouHaveAlreadyApproved.selector);
        multiSigWallet.approveWithdraw(transactionIndex);
    }
}