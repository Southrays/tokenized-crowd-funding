//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "../../../src/multi-sig-funds-distribution/MultiSigWallet.sol";

contract OwnershipViewFunctions is Test {
    //////////////////////////////
    /////     Variables     /////
    ////////////////////////////
    MultiSigWallet multiSigWallet;
    address[] ownersList;

    uint256 constant AMOUNT = 1 ether;
    uint256 constant DOUBLE_AMOUNT = 2 ether;
    
    address owner1;
    address owner2;
    address owner3;
    address owner4;
    address owner5;
    address owner6;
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
        owner6 = makeAddr("owner6");

        user1 = makeAddr("user1");

        vm.deal(owner1, 10 ether);
        vm.deal(owner2, 10 ether);
        vm.deal(owner3, 10 ether);
        vm.deal(owner4, 10 ether);
        vm.deal(owner5, 10 ether);
        vm.deal(user1, 10 ether);

        ownersList = [owner1, owner2, owner3, owner4, owner5, owner6];
        multiSigWallet = new MultiSigWallet(ownersList);
    }



    /////////////////////////////////////
    /////     Get Owners Tests     /////
    ///////////////////////////////////
    function testGetOwners() public view {
        address[] memory sampleOwnersList = multiSigWallet.getOwners();

        assertTrue(sampleOwnersList.length >= 5);
        assertEq(sampleOwnersList[0], ownersList[0]);
        assertEq(sampleOwnersList[1], ownersList[1]);
        assertEq(sampleOwnersList[2], ownersList[2]);
        assertEq(sampleOwnersList[3], ownersList[3]);
        assertEq(sampleOwnersList[4], ownersList[4]);
    }


    function testCheckIfOwner() public view {
        bool isOwner1 = multiSigWallet.checkIfOwner(owner1);
        bool isOwner2 = multiSigWallet.checkIfOwner(user1);

        assertTrue(isOwner1);
        assertTrue(!isOwner2);
    }


    function testAddOwnerApprovedBy() public {
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(user1);
        uint256 requestIndex = multiSigWallet.s_addOwnerRequestIndex();

        vm.prank(owner1);
        multiSigWallet.approveAddOwner(requestIndex);
        vm.prank(owner2);
        multiSigWallet.approveAddOwner(requestIndex);

        bool owner1Approved = multiSigWallet.addOwnerApprovedBy(owner1, requestIndex);
        bool owner2Approved = multiSigWallet.addOwnerApprovedBy(owner2, requestIndex);

        assertTrue(owner1Approved);
        assertTrue(owner2Approved);
    }


    function testGetAddOwnerRequest() public {
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(user1);
        uint256 requestIndex = multiSigWallet.s_addOwnerRequestIndex();

        MultiSigWallet.OwnersRequests memory addOwnerRequest = multiSigWallet.getAddOwnerRequest(requestIndex);
        assertEq(addOwnerRequest.user, user1);
    }


    function testRemoveOwnerApprovedBy() public {
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner6);
        uint256 requestIndex = multiSigWallet.s_removeOwnerRequestIndex();

        vm.prank(owner1);
        multiSigWallet.approveRemoveOwner(requestIndex);

        bool owner1Approved = multiSigWallet.removalApprovedBy(owner1, requestIndex);

        assertTrue(owner1Approved);
    }


    function testGetRemoveOwnerRequest() public {
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner6);
        uint256 requestIndex = multiSigWallet.s_removeOwnerRequestIndex();

        MultiSigWallet.OwnersRequests memory removeOwnerRequest = multiSigWallet.getRemoveOwnerRequest(requestIndex);
        assertEq(removeOwnerRequest.user, owner6);
    }
}