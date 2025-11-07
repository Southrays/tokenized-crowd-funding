//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {KariToken} from "../../src/token/KariToken.sol";
import {TokenizedCrowdFunding} from "../../src/TokenizedCrowdFunding.sol";

contract FundTest is Test {
    //////////////////////////////
    /////     Variables     /////
    ////////////////////////////
    KariToken i_token;
    TokenizedCrowdFunding tokenizedCrowdFunding;

    address multiSigWalletAddress;
    address owner1;
    address user1;
    address user2;

    uint256 constant AMOUNT = 1 ether;
    uint256 constant EXCESS_AMOUNT = 120 ether;
    uint256 constant FUNDING_DURATION = 30 days;


    ////////////////////////////////
    /////     SetUp Tests     /////
    //////////////////////////////
    function setUp() public {
        multiSigWalletAddress = makeAddr("multiSigWalletAddress");
        owner1 = makeAddr("owner1");
        user1 = makeAddr("user1");
        user2 = makeAddr("user2");

        vm.deal(user1, 10 ether);
        vm.deal(user2, 150 ether);

        vm.startPrank(owner1);
        i_token = new KariToken();
        tokenizedCrowdFunding = new TokenizedCrowdFunding(address(i_token), multiSigWalletAddress);
        i_token.setMinter(address(tokenizedCrowdFunding));
        vm.stopPrank();
    }



    //////////////////////////////////
    /////     Receive Tests     /////
    ////////////////////////////////
    function testReceiveFunctionFundsContract() public {
        uint256 previousContractBalance = tokenizedCrowdFunding.totalFunds();

        vm.prank(user1);
        (bool success, ) = address(tokenizedCrowdFunding).call{value: AMOUNT}("");
        assertTrue(success);

        uint256 currentContractBalance = tokenizedCrowdFunding.totalFunds();

        assertEq(currentContractBalance, previousContractBalance + AMOUNT);
    }

    function testReceiveFunctionSendsTokensToFunder() public {
        uint256 previousUserTokenBalance = i_token.balanceOf(user1);

        vm.prank(user1);
        (bool success, ) = address(tokenizedCrowdFunding).call{value: AMOUNT}("");
        assertTrue(success);

        uint256 currentUserTokenBalance = i_token.balanceOf(user1);

        assertEq(currentUserTokenBalance, previousUserTokenBalance + AMOUNT);
    }


    function testEmitReceiveDeposit() public {
        vm.prank(user1);
        vm.expectEmit(true, true, false, true);
        emit TokenizedCrowdFunding.FundedEth(user1, AMOUNT);
        (bool success, ) = address(tokenizedCrowdFunding).call{value: AMOUNT}("");
        assertTrue(success);
    }


    function testRevertIfReceiveFundAmountIsZero() public {
        vm.prank(owner1);
        vm.expectRevert(TokenizedCrowdFunding.SendMoreEth.selector);
        (bool success, ) = address(tokenizedCrowdFunding).call{value: 0}("");
        assertTrue(success);
    }



    // ///////////////////////////////////
    // /////     Fallback Tests     /////
    // /////////////////////////////////
    function testFallbackFunctionFundsContract() public {
        uint256 previousContractBalance = address(tokenizedCrowdFunding).balance;

        vm.prank(user1);
        (bool success, ) = address(tokenizedCrowdFunding).call{value: AMOUNT}(abi.encodeWithSignature("nonExistentFunction()"));
        assertTrue(success);

        uint256 currentContractBalance = address(tokenizedCrowdFunding).balance;

        assertEq(currentContractBalance, previousContractBalance + AMOUNT);
    }

    function testFallbackFunctionSendsTokensToFunder() public {
        uint256 previousUserTokenBalance = i_token.balanceOf(user1);

        vm.prank(user1);
        (bool success, ) = address(tokenizedCrowdFunding).call{value: AMOUNT}(abi.encodeWithSignature("nonExistentFunction()"));
        assertTrue(success);

        uint256 currentUserTokenBalance = i_token.balanceOf(user1);

        assertEq(currentUserTokenBalance, previousUserTokenBalance + AMOUNT);
    }


    function testEmitFallbackDeposit() public {
        vm.prank(user1);
        vm.expectEmit(true, true, false, true);
        emit TokenizedCrowdFunding.FundedEth(user1, AMOUNT);
        (bool success, ) = address(tokenizedCrowdFunding).call{value: AMOUNT}(abi.encodeWithSignature("nonExistentFunction()"));
        assertTrue(success);
    }


    function testRevertIfFallbackFundAmountIsZero() public {
        vm.prank(user1);
        vm.expectRevert(TokenizedCrowdFunding.SendMoreEth.selector);
        (bool success, ) = address(tokenizedCrowdFunding).call{value: 0}(abi.encodeWithSignature("nonExistentFunction()"));
        assertTrue(success);
    }



    // ///////////////////////////////
    // /////     Fund Tests     /////
    // /////////////////////////////
    function testFund() public {
        uint256 previousContractBalance = address(tokenizedCrowdFunding).balance;
        uint256 previousTotalFunded = tokenizedCrowdFunding.s_totalFunded();

        vm.prank(user1);
        tokenizedCrowdFunding.fund{value: AMOUNT}();

        uint256 currentContractBalance = address(tokenizedCrowdFunding).balance;
        uint256 currentTotalFunded = tokenizedCrowdFunding.s_totalFunded();

        assertEq(currentContractBalance, previousContractBalance + AMOUNT);
        assertEq(currentTotalFunded, previousTotalFunded + AMOUNT);
    }


    function testFundSendsTokensToFunder() public {
        uint256 previousUserTokenBalance = i_token.balanceOf(user1);

        vm.prank(user1);
        tokenizedCrowdFunding.fund{value: AMOUNT}();

        uint256 currentUserTokenBalance = i_token.balanceOf(user1);

        assertEq(currentUserTokenBalance, previousUserTokenBalance + AMOUNT);
    }


    function testFundingGoalUpdatesWhenReached() public {
        vm.prank(user2);
        tokenizedCrowdFunding.fund{value: EXCESS_AMOUNT}();

        assertTrue(tokenizedCrowdFunding.s_fundingGoalReached());
    }


    function testEmitFundDeposit() public {
        vm.prank(user1);
        vm.expectEmit(true, true, false, true);
        emit TokenizedCrowdFunding.FundedEth(user1, AMOUNT);
        tokenizedCrowdFunding.fund{value: AMOUNT}();
    }


    function testRevertIfFundAmountIsZero() public {
        vm.prank(user1);
        vm.expectRevert(TokenizedCrowdFunding.SendMoreEth.selector);
        tokenizedCrowdFunding.fund{value: 0}();
    }


    function testRevertIfFundingGoalHasBeenReached() public {
        vm.prank(user2);
        tokenizedCrowdFunding.fund{value: EXCESS_AMOUNT}();

        vm.prank(user1);
        vm.expectRevert(TokenizedCrowdFunding.FundingGoalHasBeenReached.selector);
        tokenizedCrowdFunding.fund{value: AMOUNT}();
    }


    function testRevertIfFundingDeadlineHasBeenReached() public {
        vm.prank(user1);
        vm.warp(block.timestamp + FUNDING_DURATION + 1);
        vm.expectRevert(TokenizedCrowdFunding.FundingHasClosed.selector);
        tokenizedCrowdFunding.fund{value: AMOUNT}();
    }
}