//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "../../../src/multi-sig-funds-distribution/MultiSigWallet.sol";

contract RequestRemoveOwner is Test {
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



    ///////////////////////////////////////////////
    /////     Request Remove Owner Tests     /////
    /////////////////////////////////////////////
    function testRequestRemoveOwner() public {
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner6);

        uint256 removeRequestIndex = multiSigWallet.s_removeOwnerRequestIndex();
        MultiSigWallet.OwnersRequests memory s_requestRemoveOwners = multiSigWallet.getRemoveOwnerRequest(removeRequestIndex);

        assertEq(s_requestRemoveOwners.user, owner6);
        assertEq(s_requestRemoveOwners.requestIndex, removeRequestIndex);
    }


    function testEmitRequestRemoveOwner() public {
        uint256 removeRequestIndex1 = multiSigWallet.s_removeOwnerRequestIndex();

        vm.prank(owner1);
        vm.expectEmit(true, true, false, true);
        emit MultiSigWallet.requestedRemoveOwners(owner7, removeRequestIndex1);
        multiSigWallet.requestRemoveOwner(owner7);
    }


    function testRequestRemovalOfMultipleOwners() public {
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner7);
        uint256 removeRequestIndex1 = multiSigWallet.s_removeOwnerRequestIndex();
        MultiSigWallet.OwnersRequests memory s_requestRemoveOwner1 = multiSigWallet.getRemoveOwnerRequest(removeRequestIndex1);

        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner6);
        uint256 removeRequestIndex2 = multiSigWallet.s_removeOwnerRequestIndex();
        MultiSigWallet.OwnersRequests memory s_requestRemoveOwner2 = multiSigWallet.getRemoveOwnerRequest(removeRequestIndex2);

        assertEq(s_requestRemoveOwner1.user, owner7);
        assertEq(s_requestRemoveOwner2.user, owner6);
        assertEq(s_requestRemoveOwner1.requestIndex, removeRequestIndex1);
        assertEq(s_requestRemoveOwner2.requestIndex, removeRequestIndex2);
    }


    function testRevertRemovalRequestIfOwnersWouldBeLessThanFive() public {
        //Removing the owner7 makes the owners to be 6 in total.
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner7);
        uint256 removeRequestIndex1 = multiSigWallet.s_removeOwnerRequestIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveRemoveOwner(removeRequestIndex1);
        }
        vm.prank(owner1);
        multiSigWallet.removeOwner(removeRequestIndex1);


        //Removing the owner6 makes the owners to be 5 in total.
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner6);

        uint256 removeRequestIndex2 = multiSigWallet.s_removeOwnerRequestIndex();
        s_sampleOwnersList = multiSigWallet.getOwners();

        for (uint256 i = 0; i < s_sampleOwnersList.length; i++) {
            vm.prank(s_sampleOwnersList[i]);
            multiSigWallet.approveRemoveOwner(removeRequestIndex2);
        }
        vm.prank(owner1);
        multiSigWallet.removeOwner(removeRequestIndex2);

        //Requests Removal of owner5 would make the owners to be 5 in total but should revert.
        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.OwnersMustBeUpTo5.selector);
        multiSigWallet.requestRemoveOwner(owner5);
    }  


    function testRevertRemoveRequestIfNonOwnerTriesToRemoveOwner() public {
        vm.prank(user1);
        vm.expectRevert(MultiSigWallet.MustBeOwner.selector);
        multiSigWallet.requestRemoveOwner(owner6);
    }


    function testRevertRemovalRequestIfUserIsNotAnOwner() public {
        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.ThisUserIsNotAnOwner.selector);
        multiSigWallet.requestRemoveOwner(user1);
    }


    function testRevertIfRemovalRequestHasAlreadyBeenSent() public {
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner7);

        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.RequestHasAlreadyBeenSent.selector);
        multiSigWallet.requestRemoveOwner(owner7);
    }
}