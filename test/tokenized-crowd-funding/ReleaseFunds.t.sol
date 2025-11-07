//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {KariToken} from "../../src/token/KariToken.sol";
import {TokenizedCrowdFunding} from "../../src/TokenizedCrowdFunding.sol";

contract ReleaseFundsTest is Test {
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



    ////////////////////////////////////////
    /////     Release Funds Tests     /////
    //////////////////////////////////////
    function testReleaseFunds() public {
        vm.prank(user2);
        tokenizedCrowdFunding.fund{value: EXCESS_AMOUNT}();

        uint256 previousContractBalance = address(tokenizedCrowdFunding).balance;

        vm.prank(user2);
        tokenizedCrowdFunding.releaseFunds();

        uint256 currentContractBalance = address(tokenizedCrowdFunding).balance;

        assertEq(currentContractBalance, previousContractBalance - EXCESS_AMOUNT);
    }


    function testReleaseFundsAreSentToMultiSigWallet() public {
        vm.prank(user2);
        tokenizedCrowdFunding.fund{value: EXCESS_AMOUNT}();

        uint256 previousMultiSigWalletBalance = multiSigWalletAddress.balance;

        vm.prank(user2);
        tokenizedCrowdFunding.releaseFunds();

        uint256 currentMultiSigWalletBalance = multiSigWalletAddress.balance;

        assertEq(currentMultiSigWalletBalance, previousMultiSigWalletBalance + EXCESS_AMOUNT);
    }


    function testReleaseFundsUpdatesState() public {
        vm.prank(user2);
        tokenizedCrowdFunding.fund{value: EXCESS_AMOUNT}();

        vm.prank(user2);
        tokenizedCrowdFunding.releaseFunds();

        assertTrue(tokenizedCrowdFunding.s_fundsReleased());
    }


    function testEmitReleaseFunds() public {
        vm.prank(user2);
        tokenizedCrowdFunding.fund{value: EXCESS_AMOUNT}();

        vm.prank(user2);
        vm.expectEmit(true, true, false, true);
        emit TokenizedCrowdFunding.ReleasedFunds(multiSigWalletAddress, EXCESS_AMOUNT);
        tokenizedCrowdFunding.releaseFunds();
    }


    function testRevertIfFundsHaveAlreadyBeenReleased() public {
        vm.prank(user2);
        tokenizedCrowdFunding.fund{value: EXCESS_AMOUNT}();

        vm.prank(user2);
        tokenizedCrowdFunding.releaseFunds();

        vm.prank(user2);
        vm.expectRevert(TokenizedCrowdFunding.FundsHaveAlreadyBeenReleased.selector);
        tokenizedCrowdFunding.releaseFunds();
    }


    function testRevertReleaseFundsIfFundingGoalWasNotReach() public {
        vm.prank(user2);
        tokenizedCrowdFunding.fund{value: AMOUNT}();

        vm.prank(user2);
        vm.expectRevert(TokenizedCrowdFunding.FundingGoalWasNotReached.selector);
        tokenizedCrowdFunding.releaseFunds();
    }
}