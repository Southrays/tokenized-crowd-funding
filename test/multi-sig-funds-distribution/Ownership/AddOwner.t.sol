//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "../../../src/multi-sig-funds-distribution/MultiSigWallet.sol";

contract AddOwners is Test {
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
    address user3;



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
        user3 = makeAddr("user3");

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
    /////     Add Owner Tests     /////
    /////////////////////////////////
    function testAddOwner() public {
        uint256 previousOwnersList = multiSigWallet.getOwners().length;

        vm.prank(owner1);
        multiSigWallet.requestAddOwner(user1);

        uint256 requestIndex = multiSigWallet.s_addOwnerRequestIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveAddOwner(requestIndex);
        }


        vm.prank(owner1);
        multiSigWallet.addOwner(requestIndex);

        bool isOwner = multiSigWallet.checkIfOwner(user1);
        uint256 currentOwnersList = multiSigWallet.getOwners().length;

        assertTrue(isOwner);
        assertEq(currentOwnersList, previousOwnersList + 1);
    }


    function testEmitAddOwner() public {
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(user1);

        uint256 requestIndex = multiSigWallet.s_addOwnerRequestIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveAddOwner(requestIndex);
        }

        vm.prank(owner1);
        vm.expectEmit(true, true, false, true);
        emit MultiSigWallet.addedOwner(user1, requestIndex);
        multiSigWallet.addOwner(requestIndex);
    }


    function testAddMultipleOwners() public {
        uint256 previousOwnersList = multiSigWallet.getOwners().length;

        vm.prank(owner1);
        multiSigWallet.requestAddOwner(user1);
        uint256 requestIndex1 = multiSigWallet.s_addOwnerRequestIndex();

        vm.prank(owner2);
        multiSigWallet.requestAddOwner(user2);
        uint256 requestIndex2 = multiSigWallet.s_addOwnerRequestIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveAddOwner(requestIndex1);
        }

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveAddOwner(requestIndex2);
        }


        vm.prank(owner1);
        multiSigWallet.addOwner(requestIndex1);

        vm.prank(owner3);
        multiSigWallet.addOwner(requestIndex2);

        bool isOwner1 = multiSigWallet.checkIfOwner(user1);
        bool isOwner2 = multiSigWallet.checkIfOwner(user2);
        uint256 currentOwnersList = multiSigWallet.getOwners().length;

        assertTrue(isOwner1);
        assertTrue(isOwner2);
        assertEq(currentOwnersList, previousOwnersList + 2);
    }


    function testRevertIfOwnersAreUpToSeven() public {
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(user1);
        uint256 requestIndex1 = multiSigWallet.s_addOwnerRequestIndex();

        vm.prank(owner2);
        multiSigWallet.requestAddOwner(user2);
        uint256 requestIndex2 = multiSigWallet.s_addOwnerRequestIndex();

        vm.prank(owner3);
        multiSigWallet.requestAddOwner(user3);
        uint256 requestIndex3 = multiSigWallet.s_addOwnerRequestIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveAddOwner(requestIndex1);
        }

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveAddOwner(requestIndex2);
        }

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveAddOwner(requestIndex3);
        }


        vm.prank(owner1);
        multiSigWallet.addOwner(requestIndex1);

        vm.prank(owner2);
        multiSigWallet.addOwner(requestIndex2);

        vm.prank(owner3);
        vm.expectRevert(MultiSigWallet.OwnersAreComplete.selector);
        multiSigWallet.addOwner(requestIndex3);
    }


    function testRevertIfNonOwnerTriesToAddOwner() public {
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(user1);

        uint256 requestIndex = multiSigWallet.s_addOwnerRequestIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveAddOwner(requestIndex);
        }


        vm.prank(user1);
        vm.expectRevert(MultiSigWallet.MustBeOwner.selector);
        multiSigWallet.addOwner(requestIndex);
    }


    function testRevertIfAddRequestHasBeenCompleted() public {
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(user1);

        uint256 requestIndex = multiSigWallet.s_addOwnerRequestIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveAddOwner(requestIndex);
        }


        vm.prank(owner1);
        multiSigWallet.addOwner(requestIndex);

        vm.prank(owner2);
        vm.expectRevert(MultiSigWallet.ThisRequestHasBeenCompleted.selector);
        multiSigWallet.addOwner(requestIndex);
    }


    function testRevertIfRequestHasLessThanFiveApprovals() public {
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(user1);

        uint256 requestIndex = multiSigWallet.s_addOwnerRequestIndex();

        for (uint256 i = 0; i < ownersList.length - 1; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveAddOwner(requestIndex);
        }


        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.YouNeedMoreApprovals.selector);
        multiSigWallet.addOwner(requestIndex);
    }
}