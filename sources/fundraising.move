module fundraising::fundraising;

use std::vector;
use sui::coin::{Self, Coin};
use sui::event;
use sui::object::{Self, UID};
use sui::sui::SUI;
use sui::tx_context::{Self, TxContext};

public struct Campaign has key {
    id: UID,
    name: vector<u8>,
    description: vector<u8>,
    admin: address,
    total_donated: u64,
    funds: Coin<SUI>,
    active: bool,
}

public struct CampaignCreated has copy, drop {
    campaign_id: ID,
    name: vector<u8>,
    description: vector<u8>,
    admin: address,
    total_donated: u64,
    active: bool,
}

public struct Donation has key, store {
    id: UID,
    donor: address,
    amount: u64,
    timestamp: u64,
}

public struct DonationMade has copy, drop {
    campaign_id: ID,
    donor: address,
    amount: u64,
    timestamp: u64,
}

public entry fun create_campaign(name: vector<u8>, description: vector<u8>, ctx: &mut TxContext) {
    let campaign = Campaign {
        id: object::new(ctx),
        name,
        description,
        admin: tx_context::sender(ctx),
        total_donated: 0,
        funds: coin::zero<SUI>(ctx),
        active: true,
    };

    event::emit(CampaignCreated {
        campaign_id: object::uid_to_inner(&campaign.id),
        name: campaign.name,
        description: campaign.description,
        admin: campaign.admin,
        total_donated: 0,
        active: true,
    });
    transfer::share_object(campaign);
}

public entry fun donate(campaign: &mut Campaign, donation: Coin<SUI>, ctx: &mut TxContext) {
    let amount = coin::value(&donation);
    transfer::public_transfer(donation, campaign.admin);

    campaign.total_donated = campaign.total_donated + amount;

    let donation = Donation {
        id: object::new(ctx),
        donor: tx_context::sender(ctx),
        amount,
        timestamp: tx_context::epoch(ctx),
    };

    event::emit(DonationMade {
        campaign_id: object::uid_to_inner(&campaign.id),
        donor: donation.donor,
        amount: donation.amount,
        timestamp: donation.timestamp,
    });

    transfer::transfer(donation, tx_context::sender(ctx));
}

public entry fun withdraw(
    campaign: &mut Campaign,
    amount: u64,
    recipient: address,
    ctx: &mut TxContext,
) {
    assert!(campaign.admin == tx_context::sender(ctx), 1);

    let coin_out = coin::split(&mut campaign.funds, amount, ctx);

    transfer::public_transfer(coin_out, recipient);
}

public entry fun close_campaign(campaign: &mut Campaign, ctx: &mut TxContext) {
    assert!(tx_context::sender(ctx) == campaign.admin, 1);
    campaign.active = false;
}
