//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "../../../src/multi-sig-funds-distribution/MultiSigWallet.sol";

contract ApproveAddOwner is Test {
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
    address owner8;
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
        owner8 = makeAddr("owner8");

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



    ////////////////////////////////////////////
    /////     Approve Add Owner Tests     /////
    //////////////////////////////////////////
    function testApproveAddOwner() public {
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(owner6);

        uint256 addRequestIndex = multiSigWallet.s_addOwnerRequestIndex();

        vm.prank(owner1);
        multiSigWallet.approveAddOwner(addRequestIndex);

        MultiSigWallet.OwnersRequests memory s_requestAddOwners = multiSigWallet.getAddOwnerRequest(addRequestIndex);

        assertEq(s_requestAddOwners.approvals, 1);
    }


    function testEmitApproveAddOwner() public {
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(owner6);

        uint256 addRequestIndex = multiSigWallet.s_addOwnerRequestIndex();

        vm.prank(owner1);
        vm.expectEmit(true, true, false, true);
        emit MultiSigWallet.approvedAddOwners(owner1, addRequestIndex);
        multiSigWallet.approveAddOwner(addRequestIndex);
    }


    function testMultipleOwnersApproveAddOwnerRequests() public {
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(owner6);

        uint256 addRequestIndex = multiSigWallet.s_addOwnerRequestIndex();

        vm.prank(owner1);
        multiSigWallet.approveAddOwner(addRequestIndex);

        vm.prank(owner2);
        multiSigWallet.approveAddOwner(addRequestIndex);

        MultiSigWallet.OwnersRequests memory s_requestAddOwners = multiSigWallet.getAddOwnerRequest(addRequestIndex);
        bool isApproved1 = multiSigWallet.addOwnerApprovedBy(owner1, addRequestIndex);
        bool isApproved2 = multiSigWallet.addOwnerApprovedBy(owner2, addRequestIndex);

        assertEq(s_requestAddOwners.approvals, 2);
        assertTrue(isApproved1);
        assertTrue(isApproved2);
    }


    function testRevertApproveAddRequestIfOwnersWouldBeMoreThanSeven() public {
        //Adding owner6 makes the owners to be 6 in total.
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(owner6);
        uint256 addRequestIndex1 = multiSigWallet.s_addOwnerRequestIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveAddOwner(addRequestIndex1);
        }
        vm.prank(owner1);
        multiSigWallet.addOwner(addRequestIndex1);


        //Requesting to Add owner7, but to approving.
        //This still Keeps the total owners at 6.
        //The use of this step is to avoid the revert in requestAddOwner().
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(owner7);
        uint256 addRequestIndex2 = multiSigWallet.s_addOwnerRequestIndex();


        //Adding owner8 makes the owners to be 7 in total.
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(owner8);
        uint256 addRequestIndex3 = multiSigWallet.s_addOwnerRequestIndex();

        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveAddOwner(addRequestIndex3);
        }
        vm.prank(owner1);
        multiSigWallet.addOwner(addRequestIndex3);


        //Finally, Adding owner7 would make the owners to be 8 in total. but should revert..
        //The contract has a max of 7 owners, so approvaing it should revert..
        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.OwnersAreComplete.selector);
        multiSigWallet.approveAddOwner(addRequestIndex2);
    }  


    function testRevertApproveAddRequestIfNonOwnerTriesToApprove() public {
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(owner6);

        uint256 addRequestIndex = multiSigWallet.s_addOwnerRequestIndex();

        vm.prank(user1);
        vm.expectRevert(MultiSigWallet.MustBeOwner.selector);
        multiSigWallet.approveAddOwner(addRequestIndex);
    }


    function testRevertApproveAddIfRequestHasAlreadyBeenSent() public {
        vm.prank(owner1);
        multiSigWallet.requestAddOwner(owner6);
        uint256 addRequestIndex = multiSigWallet.s_addOwnerRequestIndex();

        vm.prank(owner1);
        multiSigWallet.approveAddOwner(addRequestIndex);

        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.YouHaveAlreadyApproved.selector);
        multiSigWallet.approveAddOwner(addRequestIndex);
    }
}