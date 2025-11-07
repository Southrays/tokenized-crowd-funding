//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {KariToken} from "../../src/token/KariToken.sol";
import {TokenizedCrowdFunding} from "../../src/TokenizedCrowdFunding.sol";

contract TcfViewTests is Test {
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



    //////////////////////////////////////
    /////     total Funds Tests     /////
    ////////////////////////////////////
    function testTotalFunds() public {
        vm.prank(user1);
        tokenizedCrowdFunding.fund{value: AMOUNT}();

        uint256 totalFunds = tokenizedCrowdFunding.totalFunds();
        assertEq(totalFunds, AMOUNT);
    }



    /////////////////////////////////////////
    /////     Required Funds Tests     /////
    ///////////////////////////////////////
    function testRequiredFunds() public {
        vm.prank(user1);
        tokenizedCrowdFunding.fund{value: AMOUNT}();

        uint256 fundingGoal = tokenizedCrowdFunding.FUNDING_GOAL();
        uint256 requiredFunds = tokenizedCrowdFunding.requiredFunds();

        assertEq(requiredFunds, fundingGoal - AMOUNT);
    }

    function testRequiredFundsReturnsZeroIfFundingGoalIsMet() public {
        vm.prank(user2);
        tokenizedCrowdFunding.fund{value: EXCESS_AMOUNT}();

        uint256 requiredFunds = tokenizedCrowdFunding.requiredFunds();

        assertEq(requiredFunds, 0);
    }



    ////////////////////////////////////
    /////     Time Left Tests     /////
    //////////////////////////////////
    function testTimeLeft() public {
        vm.prank(user1);
        tokenizedCrowdFunding.fund{value: AMOUNT}();

        uint256 fundingDeadline = tokenizedCrowdFunding.i_fundingDeadline();
        uint256 timeLeft = tokenizedCrowdFunding.timeLeft();

        assertEq(timeLeft, fundingDeadline - block.timestamp );
    }

    function testTimeLeftReturnsZeroIfFundingDeadlineHasReached() public {
        vm.prank(user2);
        tokenizedCrowdFunding.fund{value: AMOUNT}();

        vm.warp(block.timestamp + FUNDING_DURATION + 1);
        uint256 timeLeft = tokenizedCrowdFunding.timeLeft();

        assertEq(timeLeft, 0);
    }
}