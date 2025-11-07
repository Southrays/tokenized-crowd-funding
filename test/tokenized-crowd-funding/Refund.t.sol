//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {KariToken} from "../../src/token/KariToken.sol";
import {TokenizedCrowdFunding} from "../../src/TokenizedCrowdFunding.sol";

contract ReFundTest is Test {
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



    /////////////////////////////////
    /////     ReFund Tests     /////
    ///////////////////////////////
    function testRefund() public {
        vm.prank(user1);
        tokenizedCrowdFunding.fund{value: AMOUNT}();

        uint256 previousContractBalance = address(tokenizedCrowdFunding).balance;

        vm.prank(user1);
        vm.warp(block.timestamp + FUNDING_DURATION + 1);
        tokenizedCrowdFunding.refund();

        uint256 currentContractBalance = address(tokenizedCrowdFunding).balance;

        assertEq(currentContractBalance, previousContractBalance - AMOUNT);
    }

    function testUserReceivesRefundAmount() public {
        vm.prank(user1);
        tokenizedCrowdFunding.fund{value: AMOUNT}();

        uint256 previousUserBalance = user1.balance;

        vm.prank(user1);
        vm.warp(block.timestamp + FUNDING_DURATION + 1);
        tokenizedCrowdFunding.refund();

        uint256 currentUserBalance = user1.balance;

        assertEq(currentUserBalance, previousUserBalance + AMOUNT);
    }


    function testRefundBurnsTokens() public {
        vm.prank(user1);
        tokenizedCrowdFunding.fund{value: AMOUNT}();

        uint256 previousUserTokenBalance = i_token.balanceOf(user1);

        vm.prank(user1);
        vm.warp(block.timestamp + FUNDING_DURATION + 1);
        tokenizedCrowdFunding.refund();

        uint256 currentUserTokenBalance = i_token.balanceOf(user1);

        assertEq(currentUserTokenBalance, previousUserTokenBalance - AMOUNT);
    }


    function testEmitRefund() public {
        vm.prank(user1);
        tokenizedCrowdFunding.fund{value: AMOUNT}();

        uint256 tokenBalance = i_token.balanceOf(user1);

        vm.prank(user1);
        vm.warp(block.timestamp + FUNDING_DURATION + 1);
        vm.expectEmit(true, true, false, true);
        emit TokenizedCrowdFunding.Refunded(user1, tokenBalance);
        tokenizedCrowdFunding.refund();
    }


    function testRevertRefundIfUserHasNoTokens() public {
        vm.prank(user1);
        vm.warp(block.timestamp + FUNDING_DURATION + 1);
        vm.expectRevert(TokenizedCrowdFunding.YouHaveNoTokens.selector);
        tokenizedCrowdFunding.refund();
    }


    function testRevertRefundIfFundingDeadlineHasNotReached() public {
        vm.prank(user1);
        tokenizedCrowdFunding.fund{value: AMOUNT}();

        vm.prank(user1);
        vm.expectRevert(TokenizedCrowdFunding.FundingIsStillOngoing.selector);
        tokenizedCrowdFunding.refund();
    }


    function testRevertRefundIfFundsHaveAlreadyBeenReleased() public {
        vm.prank(user2);
        tokenizedCrowdFunding.fund{value: EXCESS_AMOUNT}();

        vm.prank(user2);
        tokenizedCrowdFunding.releaseFunds();

        vm.prank(user2);
        vm.warp(block.timestamp + FUNDING_DURATION + 1);
        vm.expectRevert(TokenizedCrowdFunding.FundsHaveAlreadyBeenReleased.selector);
        tokenizedCrowdFunding.refund();
    }
}