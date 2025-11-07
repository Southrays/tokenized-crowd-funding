//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "../../../src/multi-sig-funds-distribution/MultiSigWallet.sol";

contract FundTest is Test {
    //////////////////////////////
    /////     Variables     /////
    ////////////////////////////
    MultiSigWallet multiSigWallet;
    address[] ownersList;

    uint256 constant AMOUNT = 1 ether;
    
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



    //////////////////////////////////
    /////     Receive Tests     /////
    ////////////////////////////////
    function testReceiveFunctionFundsContract() public {
        uint256 previousContractBalance = address(multiSigWallet).balance;

        vm.prank(owner1);
        (bool success, ) = address(multiSigWallet).call{value: AMOUNT}("");
        assertTrue(success);

        uint256 currentContractBalance = address(multiSigWallet).balance;

        assertEq(currentContractBalance, previousContractBalance + AMOUNT);
    }


    function testEmitReceiveDeposit() public {
        vm.prank(owner1);
        vm.expectEmit(true, true, false, true);
        emit MultiSigWallet.Deposits(owner1, AMOUNT);
        (bool success, ) = address(multiSigWallet).call{value: AMOUNT}("");
        assertTrue(success);
    }


    function testRevertIfReceiveFundAmountIsZero() public {
        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.YouNeedMoreEth.selector);
        (bool success, ) = address(multiSigWallet).call{value: 0}("");
        assertTrue(success);
    }



    ///////////////////////////////////
    /////     Fallback Tests     /////
    /////////////////////////////////
    function testFallbackFunctionFundsContract() public {
        uint256 previousContractBalance = address(multiSigWallet).balance;

        vm.prank(owner1);
        (bool success, ) = address(multiSigWallet).call{value: AMOUNT}(abi.encodeWithSignature("nonExistentFunction()"));
        assertTrue(success);

        uint256 currentContractBalance = address(multiSigWallet).balance;

        assertEq(currentContractBalance, previousContractBalance + AMOUNT);
    }


    function testEmitFallbackDeposit() public {
        vm.prank(owner1);
        vm.expectEmit(true, true, false, true);
        emit MultiSigWallet.Deposits(owner1, AMOUNT);
        (bool success, ) = address(multiSigWallet).call{value: AMOUNT}(abi.encodeWithSignature("nonExistentFunction()"));
        assertTrue(success);
    }


    function testRevertIfFallbackFundAmountIsZero() public {
        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.YouNeedMoreEth.selector);
        (bool success, ) = address(multiSigWallet).call{value: 0}(abi.encodeWithSignature("nonExistentFunction()"));
        assertTrue(success);
    }



    ///////////////////////////////
    /////     Fund Tests     /////
    /////////////////////////////
    function testFund() public {
        uint256 previousContractBalance = address(multiSigWallet).balance;

        vm.prank(owner1);
        multiSigWallet.fund{value: AMOUNT}();

        uint256 currentContractBalance = address(multiSigWallet).balance;

        assertEq(currentContractBalance, previousContractBalance + AMOUNT);
    }


    function testEmitFundDeposit() public {
        vm.prank(owner1);
        vm.expectEmit(true, true, false, true);
        emit MultiSigWallet.Deposits(owner1, AMOUNT);
        multiSigWallet.fund{value: AMOUNT}();
    }


    function testRevertIfFundAmountIsZero() public {
        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.YouNeedMoreEth.selector);
        multiSigWallet.fund{value: 0}();
    }
}