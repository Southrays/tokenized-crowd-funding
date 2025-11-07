//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "../../../src/multi-sig-funds-distribution/MultiSigWallet.sol";

contract OwnersSetupTest is Test {
    //////////////////////////////
    /////     Variables     /////
    ////////////////////////////
    MultiSigWallet multiSigWallet;
    address[] ownersList;
    address[] multiSigOwnersList;
    address[] public s_sampleOwnersList;
    
    address owner1;
    address owner2;
    address owner3;
    address owner4;
    address owner5;
    address owner6;
    address owner7;
    address owner8;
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
        owner7 = makeAddr("owner7");
        owner8 = makeAddr("owner8");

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



    ////////////////////////////////////////////
    /////     Constructor SetUp Tests     /////
    //////////////////////////////////////////
    function testOwnersSetUp() public {
        new MultiSigWallet(ownersList);

        multiSigOwnersList = multiSigWallet.getOwners();

        assertEq(multiSigOwnersList.length, ownersList.length);

        for (uint256 i =0; i < multiSigOwnersList.length; i++) {
            assertEq(multiSigOwnersList[i], ownersList[i]);
        }
    }

    function testRevertIfOwnersAreNotUnique() public {
        s_sampleOwnersList = [owner1, owner2, owner1, owner2, owner1];

        vm.expectRevert(MultiSigWallet.OwnerNotUnique.selector);
        new MultiSigWallet(s_sampleOwnersList);
    }

    function testRevertIfOwnersIncludeZeroAddress() public {
        s_sampleOwnersList = [owner1, owner2, address(0), owner3, owner4];

        vm.expectRevert(MultiSigWallet.InvalidOwner.selector);
        new MultiSigWallet(s_sampleOwnersList);
    }

    function testRevertIfOwnersAreLessThanFive() public {
        s_sampleOwnersList = [owner1, owner2, owner3, owner4];

        vm.expectRevert(MultiSigWallet.NeedMoreOwners.selector);
        new MultiSigWallet(s_sampleOwnersList);
    }

    function testRevertIfOwnersAreMoreThanSeven() public {
        s_sampleOwnersList = [owner1, owner2, owner3, owner4, owner5, owner6, owner7, owner8];

        vm.expectRevert(MultiSigWallet.OwnersMustBeLessThanSeven.selector);
        new MultiSigWallet(s_sampleOwnersList);
    }
}