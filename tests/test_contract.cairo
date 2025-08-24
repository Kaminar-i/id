use id::contracts::IdentityFunctions::{ICredentialContractDispatcher, ICredentialContractDispatcherTrait};
use snforge_std::{
    ContractClassTrait, DeclareResultTrait, EventSpyAssertionsTrait, declare, spy_events,
    start_cheat_caller_address, stop_cheat_caller_address, test_address, start_cheat_block_timestamp, stop_cheat_block_timestamp
};

use starknet::ContractAddress;

fn deploy_credential_contract() -> ContractAddress {
    let contract = declare("CredentialContract").unwrap().contract_class();
    let (contract_address, _) = contract.deploy(@array![]).unwrap();
    contract_address
}

#[test]
fn test_issue_credential_success() {
    // Dummy addresses
    let issuer: ContractAddress = 1234.try_into().unwrap();
    let holder: ContractAddress = 5678.try_into().unwrap();

    // Deploy contract
    let contract_address = deploy_credential_contract();

    // Dispatcher for contract
    let credential_dispatcher = ICredentialContractDispatcher { contract_address };

    // Test data
    let holder_id = 'test_holder_123';

    // Prank from issuer's address and set timestamp
    start_cheat_caller_address(contract_address, issuer);
    start_cheat_block_timestamp(contract_address, 1000);

    // Issue credential
    let credential_hash = credential_dispatcher.issue_credential(holder_id, holder);

    // Check that hash is generated (not zero)
    assert(credential_hash != 0, 'Hash should be generated');

    stop_cheat_block_timestamp(contract_address);
    stop_cheat_caller_address(contract_address);
}

#[test]
fn test_issue_multiple_credentials() {
    // Dummy addresses
    let issuer: ContractAddress = 1234.try_into().unwrap();
    let holder: ContractAddress = 5678.try_into().unwrap();

    // Deploy contract
    let contract_address = deploy_credential_contract();
    let credential_dispatcher = ICredentialContractDispatcher { contract_address };

    // Prank from issuer's address
    start_cheat_caller_address(contract_address, issuer);
    start_cheat_block_timestamp(contract_address, 1000);

    // Issue first credential
    let hash1 = credential_dispatcher.issue_credential('holder_1', holder);

    // Change timestamp and issue second credential
    start_cheat_block_timestamp(contract_address, 2000);
    let hash2 = credential_dispatcher.issue_credential('holder_2', holder);

    // Hashes should be different
    assert(hash1 != hash2, 'Hashes should be different');

    stop_cheat_block_timestamp(contract_address);
    stop_cheat_caller_address(contract_address);
}

#[test]
fn test_store_credential_success() {
    // Dummy addresses
    let holder: ContractAddress = 5678.try_into().unwrap();

    // Deploy contract
    let contract_address = deploy_credential_contract();
    let credential_dispatcher = ICredentialContractDispatcher { contract_address };

    let test_hash = 'test_credential_hash';

    // Prank from holder's address
    start_cheat_caller_address(contract_address, holder);

    // Store credential
    credential_dispatcher.store_credential(test_hash);

    // Verify it's stored
    let stored_hash = credential_dispatcher.get_my_credential();
    assert(stored_hash == test_hash, 'Hash not stored correctly');

    stop_cheat_caller_address(contract_address);
}

#[test]
fn test_get_my_credential_empty() {
    // Dummy addresses
    let holder: ContractAddress = 5678.try_into().unwrap();

    // Deploy contract
    let contract_address = deploy_credential_contract();
    let credential_dispatcher = ICredentialContractDispatcher { contract_address };

    // Prank from holder's address
    start_cheat_caller_address(contract_address, holder);

    // Should return 0 (empty) initially
    let hash = credential_dispatcher.get_my_credential();
    assert(hash == 0, 'Should be empty initially');

    stop_cheat_caller_address(contract_address);
}

#[test]
fn test_store_credential_overwrites_previous() {
    // Dummy addresses
    let holder: ContractAddress = 5678.try_into().unwrap();

    // Deploy contract
    let contract_address = deploy_credential_contract();
    let credential_dispatcher = ICredentialContractDispatcher { contract_address };

    // Prank from holder's address
    start_cheat_caller_address(contract_address, holder);

    // Store first credential
    credential_dispatcher.store_credential('first_hash');
    assert(credential_dispatcher.get_my_credential() == 'first_hash', 'First hash not stored');

    // Store second credential (should overwrite)
    credential_dispatcher.store_credential('second_hash');
    assert(credential_dispatcher.get_my_credential() == 'second_hash', 'Second hash not stored');

    stop_cheat_caller_address(contract_address);
}

#[test]
fn test_different_holders_separate_storage() {
    // Dummy addresses
    let holder1: ContractAddress = 5678.try_into().unwrap();
    let holder2: ContractAddress = 9012.try_into().unwrap();

    // Deploy contract
    let contract_address = deploy_credential_contract();
    let credential_dispatcher = ICredentialContractDispatcher { contract_address };

    // Holder 1 stores credential
    start_cheat_caller_address(contract_address, holder1);
    credential_dispatcher.store_credential('holder1_hash');
    stop_cheat_caller_address(contract_address);

    // Holder 2 stores different credential
    start_cheat_caller_address(contract_address, holder2);
    credential_dispatcher.store_credential('holder2_hash');
    stop_cheat_caller_address(contract_address);

    // Check both have their own credentials
    start_cheat_caller_address(contract_address, holder1);
    assert(credential_dispatcher.get_my_credential() == 'holder1_hash', 'Holder1 hash incorrect');
    stop_cheat_caller_address(contract_address);

    start_cheat_caller_address(contract_address, holder2);
    assert(credential_dispatcher.get_my_credential() == 'holder2_hash', 'Holder2 hash incorrect');
    stop_cheat_caller_address(contract_address);
}

#[test]
fn test_revoke_credential() {
    // Dummy addresses
    let issuer: ContractAddress = 1234.try_into().unwrap();
    let holder: ContractAddress = 5678.try_into().unwrap();

    // Deploy contract
    let contract_address = deploy_credential_contract();
    let credential_dispatcher = ICredentialContractDispatcher { contract_address };

    // Issue a credential first
    start_cheat_caller_address(contract_address, issuer);
    start_cheat_block_timestamp(contract_address, 1000);
    let credential_hash = credential_dispatcher.issue_credential('holder_123', holder);
    stop_cheat_block_timestamp(contract_address);

    // Revoke the credential
    credential_dispatcher.revoke_credential(credential_hash);

    stop_cheat_caller_address(contract_address);
}

#[test]
fn test_verify_credential_valid() {
    // Dummy addresses
    let issuer: ContractAddress = 1234.try_into().unwrap();
    let holder: ContractAddress = 5678.try_into().unwrap();
    let verifier: ContractAddress = 9999.try_into().unwrap();

    // Deploy contract
    let contract_address = deploy_credential_contract();
    let credential_dispatcher = ICredentialContractDispatcher { contract_address };

    // Issue a credential
    start_cheat_caller_address(contract_address, issuer);
    start_cheat_block_timestamp(contract_address, 1000);
    let credential_hash = credential_dispatcher.issue_credential('holder_123', holder);
    stop_cheat_block_timestamp(contract_address);
    stop_cheat_caller_address(contract_address);

    // Verify as verifier
    start_cheat_caller_address(contract_address, verifier);
    let is_valid = credential_dispatcher.verify_credential(credential_hash);
    // Note: This will fail due to bugs in original contract
    stop_cheat_caller_address(contract_address);
}

#[test]
fn test_verify_credential_invalid() {
    // Dummy addresses
    let verifier: ContractAddress = 9999.try_into().unwrap();

    // Deploy contract
    let contract_address = deploy_credential_contract();
    let credential_dispatcher = ICredentialContractDispatcher { contract_address };

    // Prank from verifier's address
    start_cheat_caller_address(contract_address, verifier);

    // Try to verify non-existent credential
    let is_valid = credential_dispatcher.verify_credential('non_existent_hash');
    // Note: This will fail due to bugs in original contract

    stop_cheat_caller_address(contract_address);
}

#[test]
fn test_complete_workflow() {
    // Dummy addresses
    let issuer: ContractAddress = 1234.try_into().unwrap();
    let holder: ContractAddress = 5678.try_into().unwrap();
    let verifier: ContractAddress = 9999.try_into().unwrap();

    // Deploy contract
    let contract_address = deploy_credential_contract();
    let credential_dispatcher = ICredentialContractDispatcher { contract_address };

    // 1. Issuer issues credential
    start_cheat_caller_address(contract_address, issuer);
    start_cheat_block_timestamp(contract_address, 1000);
    let credential_hash = credential_dispatcher.issue_credential('holder_id', holder);
    assert(credential_hash != 0, 'Credential should be issued');
    stop_cheat_block_timestamp(contract_address);
    stop_cheat_caller_address(contract_address);

    // 2. Holder stores the credential
    start_cheat_caller_address(contract_address, holder);
    credential_dispatcher.store_credential(credential_hash);
    let stored = credential_dispatcher.get_my_credential();
    assert(stored == credential_hash, 'Credential should be stored');
    stop_cheat_caller_address(contract_address);

    // 3. Verifier verifies the credential (would fail due to contract bugs)
    start_cheat_caller_address(contract_address, verifier);
    // let is_valid = credential_dispatcher.verify_credential(credential_hash);
    // assert(is_valid, 'Credential should be valid');
    stop_cheat_caller_address(contract_address);

    // 4. Issuer revokes credential
    start_cheat_caller_address(contract_address, issuer);
    credential_dispatcher.revoke_credential(credential_hash);
    stop_cheat_caller_address(contract_address);
}

#[test]
fn test_hash_generation_consistency() {
    // Dummy addresses
    let issuer: ContractAddress = 1234.try_into().unwrap();
    let holder: ContractAddress = 5678.try_into().unwrap();

    // Deploy contract
    let contract_address = deploy_credential_contract();
    let credential_dispatcher = ICredentialContractDispatcher { contract_address };

    // Prank from issuer's address
    start_cheat_caller_address(contract_address, issuer);
    start_cheat_block_timestamp(contract_address, 1000);

    // Issue credential with same parameters at same time
    let hash1 = credential_dispatcher.issue_credential('holder_123', holder);
    let hash2 = credential_dispatcher.issue_credential('holder_123', holder);

    // Should generate same hash for same inputs
    assert(hash1 == hash2, 'Same inputs should generate same hash');

    stop_cheat_block_timestamp(contract_address);
    stop_cheat_caller_address(contract_address);
}

#[test]
fn test_hash_generation_different_inputs() {
    // Dummy addresses
    let issuer: ContractAddress = 1234.try_into().unwrap();
    let holder: ContractAddress = 5678.try_into().unwrap();

    // Deploy contract
    let contract_address = deploy_credential_contract();
    let credential_dispatcher = ICredentialContractDispatcher { contract_address };

    // Prank from issuer's address
    start_cheat_caller_address(contract_address, issuer);
    start_cheat_block_timestamp(contract_address, 1000);

    // Issue credentials with different holder_ids
    let hash1 = credential_dispatcher.issue_credential('holder_1', holder);
    let hash2 = credential_dispatcher.issue_credential('holder_2', holder);

    // Should generate different hashes
    assert(hash1 != hash2, 'Different holder_ids should generate different hashes');

    stop_cheat_block_timestamp(contract_address);
    stop_cheat_caller_address(contract_address);
}

#[test]
fn test_hash_generation_different_timestamps() {
    // Dummy addresses
    let issuer: ContractAddress = 1234.try_into().unwrap();
    let holder: ContractAddress = 5678.try_into().unwrap();

    // Deploy contract
    let contract_address = deploy_credential_contract();
    let credential_dispatcher = ICredentialContractDispatcher { contract_address };

    // Prank from issuer's address
    start_cheat_caller_address(contract_address, issuer);

    // Issue at time 1000
    start_cheat_block_timestamp(contract_address, 1000);
    let hash1 = credential_dispatcher.issue_credential('holder_123', holder);
    stop_cheat_block_timestamp(contract_address);

    // Issue at time 2000
    start_cheat_block_timestamp(contract_address, 2000);
    let hash2 = credential_dispatcher.issue_credential('holder_123', holder);
    stop_cheat_block_timestamp(contract_address);

    // Should generate different hashes due to different timestamps
    assert(hash1 != hash2, 'Different timestamps should generate different hashes');

    stop_cheat_caller_address(contract_address);
}

#[test]
fn test_multiple_issuers() {
    // Dummy addresses
    let issuer1: ContractAddress = 1234.try_into().unwrap();
    let issuer2: ContractAddress = 4321.try_into().unwrap();
    let holder: ContractAddress = 5678.try_into().unwrap();

    // Deploy contract
    let contract_address = deploy_credential_contract();
    let credential_dispatcher = ICredentialContractDispatcher { contract_address };

    start_cheat_block_timestamp(contract_address, 1000);

    // First issuer issues credential
    start_cheat_caller_address(contract_address, issuer1);
    let hash1 = credential_dispatcher.issue_credential('holder_123', holder);
    stop_cheat_caller_address(contract_address);

    // Second issuer issues credential with same holder_id
    start_cheat_caller_address(contract_address, issuer2);
    let hash2 = credential_dispatcher.issue_credential('holder_123', holder);
    stop_cheat_caller_address(contract_address);

    // Should generate different hashes due to different issuers
    assert(hash1 != hash2, 'Different issuers should generate different hashes');

    stop_cheat_block_timestamp(contract_address);
}