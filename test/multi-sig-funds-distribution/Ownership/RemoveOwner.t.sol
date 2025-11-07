//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "../../../src/multi-sig-funds-distribution/MultiSigWallet.sol";

contract RemoveOwner is Test {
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
    address owner6;
    address owner7;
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
        owner6 = makeAddr("owner6");
        owner7 = makeAddr("owner7");

        user1 = makeAddr("user1");
        user2 = makeAddr("user2");
        user3 = makeAddr("user3");

        vm.deal(owner1, 10 ether);
        vm.deal(owner2, 10 ether);
        vm.deal(owner3, 10 ether);
        vm.deal(owner4, 10 ether);
        vm.deal(owner5, 10 ether);
        vm.deal(user1, 10 ether);

        ownersList = [owner1, owner2, owner3, owner4, owner5, owner6, owner7];
        multiSigWallet = new MultiSigWallet(ownersList);
    }



    ///////////////////////////////////////
    /////     Remove Owner Tests     /////
    /////////////////////////////////////
    function testRemoveOwner() public {
        uint256 previousOwnersList = multiSigWallet.getOwners().length;

        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner6);

        uint256 removeRequestIndex = multiSigWallet.s_removeOwnerRequestIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveRemoveOwner(removeRequestIndex);
        }


        vm.prank(owner1);
        multiSigWallet.removeOwner(removeRequestIndex);

        bool isOwner = multiSigWallet.checkIfOwner(owner6);
        uint256 currentOwnersList = multiSigWallet.getOwners().length;

        assertTrue(!isOwner);
        assertEq(currentOwnersList, previousOwnersList - 1);
    }


    function testEmitRemoveOwner() public {
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner6);

        uint256 removeRequestIndex = multiSigWallet.s_removeOwnerRequestIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveRemoveOwner(removeRequestIndex);
        }

        vm.prank(owner1);
        vm.expectEmit(true, true, false, true);
        emit MultiSigWallet.removedOwner(owner6, removeRequestIndex);
        multiSigWallet.removeOwner(removeRequestIndex);
    }


    function testRemoveMultipleOwners() public {
        uint256 previousOwnersList = multiSigWallet.getOwners().length;

        //Removing the first owner
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner7);

        uint256 removeRequestIndex1 = multiSigWallet.s_removeOwnerRequestIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveRemoveOwner(removeRequestIndex1);
        }

        vm.prank(owner1);
        multiSigWallet.removeOwner(removeRequestIndex1);


        //Removing the second owner
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner6);

        uint256 removeRequestIndex2 = multiSigWallet.s_removeOwnerRequestIndex();
        s_sampleOwnersList = multiSigWallet.getOwners();

        for (uint256 i = 0; i < s_sampleOwnersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveRemoveOwner(removeRequestIndex2);
        }

        vm.prank(owner1);
        multiSigWallet.removeOwner(removeRequestIndex2);


        bool isOwner1 = multiSigWallet.checkIfOwner(owner7);
        bool isOwner2 = multiSigWallet.checkIfOwner(owner6);
        uint256 currentOwnersList = multiSigWallet.getOwners().length;

        assertTrue(!isOwner1);
        assertTrue(!isOwner2);
        assertEq(currentOwnersList, previousOwnersList - 2);
    }


    function testRevertRemovalIfOwnersWouldBeLessThanFive() public {
        //Requests and Approvals to Remove Owner7.
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner7);
        uint256 removeRequestIndex1 = multiSigWallet.s_removeOwnerRequestIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveRemoveOwner(removeRequestIndex1);
        }

        //Requests and Approvals to Remove Owner6.
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner6);

        uint256 removeRequestIndex2 = multiSigWallet.s_removeOwnerRequestIndex();
        s_sampleOwnersList = multiSigWallet.getOwners();

        for (uint256 i = 0; i < s_sampleOwnersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveRemoveOwner(removeRequestIndex2);
        }

        //Requests and Approvals to Remove Owner5.
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner5);

        uint256 removeRequestIndex3 = multiSigWallet.s_removeOwnerRequestIndex();
        s_sampleOwnersList = multiSigWallet.getOwners();

        for (uint256 i = 0; i < s_sampleOwnersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveRemoveOwner(removeRequestIndex3);
        }


        //Removing the owner7 makes the owners to be 6 in total.
        vm.prank(owner1);
        multiSigWallet.removeOwner(removeRequestIndex1);


        //Removing the owner6 makes the owners to be 5 in total.
        vm.prank(owner1);
        multiSigWallet.removeOwner(removeRequestIndex2);


        //Removing the owner5 makes the owners to be 4 in total, but should revert.
        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.OwnersMustBeUpTo5.selector);
        multiSigWallet.removeOwner(removeRequestIndex3);
    }  


    function testRevertIfNonOwnerTriesToRemoveOwner() public {
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner7);
        uint256 removeRequestIndex = multiSigWallet.s_removeOwnerRequestIndex();
        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveRemoveOwner(removeRequestIndex);
        }

        vm.prank(user1);
        vm.expectRevert(MultiSigWallet.MustBeOwner.selector);
        multiSigWallet.removeOwner(removeRequestIndex);
    }


    function testRevertIfRemovalHasBeenCompleted() public {
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner7);
        uint256 removeRequestIndex = multiSigWallet.s_removeOwnerRequestIndex();
        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveRemoveOwner(removeRequestIndex);
        }

        vm.prank(owner1);
        multiSigWallet.removeOwner(removeRequestIndex);

        vm.prank(owner2);
        vm.expectRevert(MultiSigWallet.ThisRequestHasBeenCompleted.selector);
        multiSigWallet.removeOwner(removeRequestIndex);
    }


    function testRevertIfRemovalHasLessThanFiveApprovals() public {
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner7);
        uint256 removeRequestIndex = multiSigWallet.s_removeOwnerRequestIndex();
        for (uint256 i = 0; i < ownersList.length - 3; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveRemoveOwner(removeRequestIndex);
        }

        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.YouNeedMoreApprovals.selector);
        multiSigWallet.removeOwner(removeRequestIndex);
    }
}