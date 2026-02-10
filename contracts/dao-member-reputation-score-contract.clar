(define-data-var contract-owner principal tx-sender)
(define-data-var dao-members-count uint u0)
(define-data-var total-reputation uint u0)
(define-data-var decay-enabled bool true)
(define-data-var decay-rate uint u5)
(define-data-var decay-interval uint u1008)
(define-data-var last-seasonal-reset uint u0)
(define-data-var join-fee uint u0)

(define-map dao-members 
    principal
    {
        reputation-score: uint,
        member-level: uint,
        votes-cast: uint,
        proposals-made: uint,
        participation-streak: uint,
        last-activity-block: uint,
        member-since: uint,
        achievements: (list 10 (string-ascii 32))
    })

(define-map member-activity-log 
    {member: principal, activity-id: uint}
    {
        activity-type: (string-ascii 32),
        reputation-earned: uint,
        stacks-block-height: uint,
        bonus-applied: bool
    })

(define-data-var next-activity-id uint u1)

(define-map proposal-votes 
    {proposal-id: uint, voter: principal}
    {vote: bool, reputation-at-vote: uint})

(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 64),
        votes-for: uint,
        votes-against: uint,
        total-weight: uint,
        is-active: bool,
        created-at: uint
    })

(define-data-var next-proposal-id uint u1)

(define-map member-delegations
    principal
    {
        delegate: principal,
        delegated-at: uint
    })

(define-map delegate-power
    principal
    {
        delegator-count: uint,
        total-delegated-weight: uint
    })

(define-data-var next-bounty-id uint u1)

(define-map bounties
    uint
    {
        creator: principal,
        title: (string-ascii 64),
        amount: uint,
        claimer: (optional principal)
    })

(define-map last-endorsement principal uint)

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-MEMBER-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-MEMBER (err u102))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-PROPOSAL-INACTIVE (err u105))
(define-constant ERR-INVALID-ACTIVITY (err u106))
(define-constant ERR-CANNOT-DELEGATE-TO-SELF (err u107))
(define-constant ERR-DELEGATE-NOT-MEMBER (err u108))
(define-constant ERR-NO-DELEGATION (err u109))
(define-constant ERR-INVALID-DECAY-RATE (err u110))
(define-constant ERR-INVALID-DECAY-INTERVAL (err u111))
(define-constant ERR-INVALID-JOIN-FEE (err u112))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u200))
(define-constant ERR-BOUNTY-NOT-FOUND (err u201))
(define-constant ERR-BOUNTY-ALREADY-CLAIMED (err u202))
(define-constant ERR-NOT-BOUNTY-CREATOR (err u203))
(define-constant ERR-BOUNTY-NOT-CLAIMED (err u204))
(define-constant ERR-ENDORSEMENT-COOLDOWN (err u300))
(define-constant ERR-CANNOT-ENDORSE-SELF (err u301))
(define-constant ERR-MIN-LEVEL-REQUIRED (err u302))

(define-constant REPUTATION-VOTE u10)
(define-constant REPUTATION-PROPOSAL u25)
(define-constant REPUTATION-STREAK-BONUS u5)
(define-constant REPUTATION-PARTICIPATION u15)
(define-constant REPUTATION-ENDORSEMENT u5)
(define-constant ENDORSEMENT-COOLDOWN u144)

(define-constant LEVEL-NOVICE u1)
(define-constant LEVEL-MEMBER u2)
(define-constant LEVEL-CONTRIBUTOR u3)
(define-constant LEVEL-LEADER u4)
(define-constant LEVEL-CHAMPION u5)

(define-read-only (get-contract-owner)
    (var-get contract-owner))

(define-read-only (get-dao-stats)
    {
        total-members: (var-get dao-members-count),
        total-reputation: (var-get total-reputation),
        next-proposal-id: (var-get next-proposal-id)
    })

(define-read-only (get-join-fee)
    (var-get join-fee))

(define-read-only (get-member-info (member principal))
    (map-get? dao-members member))

(define-read-only (get-member-level (reputation uint))
    (if (>= reputation u1000)
        LEVEL-CHAMPION
        (if (>= reputation u500)
            LEVEL-LEADER
            (if (>= reputation u200)
                LEVEL-CONTRIBUTOR
                (if (>= reputation u50)
                    LEVEL-MEMBER
                    LEVEL-NOVICE)))))

(define-read-only (get-proposal-info (proposal-id uint))
    (map-get? proposals proposal-id))

(define-read-only (get-member-vote (proposal-id uint) (member principal))
    (map-get? proposal-votes {proposal-id: proposal-id, voter: member}))

(define-read-only (calculate-voting-weight (member principal))
    (match (map-get? dao-members member)
        member-data
        (let ((reputation (get reputation-score member-data))
              (level (get member-level member-data))
              (base-weight (+ u1 (/ reputation u50) level))
              (delegated-weight (default-to u0 (get total-delegated-weight (map-get? delegate-power member)))))
            (+ base-weight delegated-weight))
        u1))

(define-read-only (get-delegation-info (member principal))
    (map-get? member-delegations member))

(define-read-only (get-delegate-power (delegate principal))
    (map-get? delegate-power delegate))

(define-read-only (has-delegation (member principal))
    (is-some (map-get? member-delegations member)))

(define-read-only (get-activity-log (member principal) (activity-id uint))
    (map-get? member-activity-log {member: member, activity-id: activity-id}))

(define-read-only (is-member (member principal))
    (is-some (map-get? dao-members member)))

(define-read-only (get-decay-config)
    {
        decay-enabled: (var-get decay-enabled),
        decay-rate: (var-get decay-rate),
        decay-interval: (var-get decay-interval),
        last-seasonal-reset: (var-get last-seasonal-reset)
    })

(define-read-only (calculate-reputation-decay (member principal))
    (match (map-get? dao-members member)
        member-data
        (let ((current-reputation (get reputation-score member-data))
              (last-activity (get last-activity-block member-data))
              (blocks-inactive (- stacks-block-height last-activity))
              (decay-periods (/ blocks-inactive (var-get decay-interval)))
              (decay-percentage (if (var-get decay-enabled)
                                   (* decay-periods (var-get decay-rate))
                                   u0))
              (capped-decay (if (> decay-percentage u100) u100 decay-percentage))
              (reputation-loss (/ (* current-reputation capped-decay) u100)))
            reputation-loss)
        u0))

(define-private (update-member-level (member principal))
    (match (map-get? dao-members member)
        member-data
        (let ((current-reputation (get reputation-score member-data))
              (new-level (get-member-level current-reputation)))
            (map-set dao-members member 
                (merge member-data {member-level: new-level}))
            (ok new-level))
        ERR-MEMBER-NOT-FOUND))

(define-private (calculate-streak-bonus (member principal))
    (match (map-get? dao-members member)
        member-data
        (let ((last-activity (get last-activity-block member-data))
              (current-block stacks-block-height)
              (streak (get participation-streak member-data)))
            (if (< (- current-block last-activity) u144)
                (+ streak u1)
                u0))
        u0))

(define-private (add-achievement (member principal) (achievement (string-ascii 32)))
    (match (map-get? dao-members member)
        member-data
        (let ((current-achievements (get achievements member-data)))
            (if (< (len current-achievements) u10)
                (begin
                    (map-set dao-members member 
                        (merge member-data 
                            {achievements: (unwrap-panic (as-max-len? (append current-achievements achievement) u10))}))
                    (ok true))
                (ok false)))
        ERR-MEMBER-NOT-FOUND))

(define-public (join-dao)
    (let ((caller tx-sender))
        (if (is-some (map-get? dao-members caller))
            ERR-ALREADY-MEMBER
            (begin
                (map-set dao-members caller
                    {
                        reputation-score: u0,
                        member-level: LEVEL-NOVICE,
                        votes-cast: u0,
                        proposals-made: u0,
                        participation-streak: u0,
                        last-activity-block: stacks-block-height,
                        member-since: stacks-block-height,
                        achievements: (list)
                    })
                (var-set dao-members-count (+ (var-get dao-members-count) u1))
                (try! (add-achievement caller "First Steps"))
                (ok caller)))))

(define-public (join-dao-paid)
    (let ((caller tx-sender)
          (fee (var-get join-fee)))
        (asserts! (> fee u0) ERR-INVALID-JOIN-FEE)
        (if (is-some (map-get? dao-members caller))
            ERR-ALREADY-MEMBER
            (begin
                (try! (stx-transfer? fee caller (var-get contract-owner)))
                (map-set dao-members caller
                    {
                        reputation-score: u0,
                        member-level: LEVEL-NOVICE,
                        votes-cast: u0,
                        proposals-made: u0,
                        participation-streak: u0,
                        last-activity-block: stacks-block-height,
                        member-since: stacks-block-height,
                        achievements: (list)
                    })
                (var-set dao-members-count (+ (var-get dao-members-count) u1))
                (try! (add-achievement caller "First Steps"))
                (ok caller)))))

(define-public (record-activity (member principal) (activity-type (string-ascii 32)) (reputation-amount uint))
    (let ((caller tx-sender))
        (asserts! (or (is-eq caller (var-get contract-owner)) (is-eq caller member)) ERR-NOT-AUTHORIZED)
        (asserts! (is-member member) ERR-MEMBER-NOT-FOUND)
        (match (map-get? dao-members member)
            member-data
            (let ((current-reputation (get reputation-score member-data))
                  (new-streak (calculate-streak-bonus member))
                  (streak-bonus (if (> new-streak u5) REPUTATION-STREAK-BONUS u0))
                  (total-reputation-earned (+ reputation-amount streak-bonus))
                  (new-reputation (+ current-reputation total-reputation-earned))
                  (activity-id (var-get next-activity-id)))
                (map-set member-activity-log 
                    {member: member, activity-id: activity-id}
                    {
                        activity-type: activity-type,
                        reputation-earned: total-reputation-earned,
                        stacks-block-height: stacks-block-height,
                        bonus-applied: (> streak-bonus u0)
                    })
                (map-set dao-members member 
                    (merge member-data 
                        {
                            reputation-score: new-reputation,
                            participation-streak: new-streak,
                            last-activity-block: stacks-block-height
                        }))
                (var-set next-activity-id (+ activity-id u1))
                (var-set total-reputation (+ (var-get total-reputation) total-reputation-earned))
                (try! (update-member-level member))
                (and (is-eq new-reputation u100)
                     (try! (add-achievement member "Century Club")))
                (and (is-eq new-reputation u500)
                     (try! (add-achievement member "Power User")))
                (ok total-reputation-earned))
            ERR-MEMBER-NOT-FOUND)))

(define-public (create-proposal (title (string-ascii 64)))
    (let ((caller tx-sender)
          (proposal-id (var-get next-proposal-id)))
        (asserts! (is-member caller) ERR-MEMBER-NOT-FOUND)
        (map-set proposals proposal-id
            {
                proposer: caller,
                title: title,
                votes-for: u0,
                votes-against: u0,
                total-weight: u0,
                is-active: true,
                created-at: stacks-block-height
            })
        (var-set next-proposal-id (+ proposal-id u1))
        (try! (record-activity caller "proposal" REPUTATION-PROPOSAL))
        (match (map-get? dao-members caller)
            member-data
            (map-set dao-members caller 
                (merge member-data 
                    {proposals-made: (+ (get proposals-made member-data) u1)}))
            false)
        (ok proposal-id)))

(define-public (vote-on-proposal (proposal-id uint) (vote bool))
    (let ((caller tx-sender)
          (voting-weight (calculate-voting-weight caller)))
        (asserts! (is-member caller) ERR-MEMBER-NOT-FOUND)
        (asserts! (is-none (map-get? proposal-votes {proposal-id: proposal-id, voter: caller})) ERR-ALREADY-VOTED)
        (match (map-get? proposals proposal-id)
            proposal-data
            (begin
                (asserts! (get is-active proposal-data) ERR-PROPOSAL-INACTIVE)
                (map-set proposal-votes 
                    {proposal-id: proposal-id, voter: caller}
                    {
                        vote: vote,
                        reputation-at-vote: (default-to u0 (get reputation-score (map-get? dao-members caller)))
                    })
                (let ((new-votes-for (if vote (+ (get votes-for proposal-data) u1) (get votes-for proposal-data)))
                      (new-votes-against (if vote (get votes-against proposal-data) (+ (get votes-against proposal-data) u1)))
                      (new-total-weight (+ (get total-weight proposal-data) voting-weight)))
                    (map-set proposals proposal-id 
                        (merge proposal-data 
                            {
                                votes-for: new-votes-for,
                                votes-against: new-votes-against,
                                total-weight: new-total-weight
                            })))
                (try! (record-activity caller "vote" REPUTATION-VOTE))
                (match (map-get? dao-members caller)
                    member-data
                    (map-set dao-members caller 
                        (merge member-data 
                            {votes-cast: (+ (get votes-cast member-data) u1)}))
                    false)
                (and (>= (default-to u0 (get votes-cast (map-get? dao-members caller))) u10)
                     (try! (add-achievement caller "Active Voter")))
                (ok voting-weight))
            ERR-PROPOSAL-NOT-FOUND)))

(define-public (close-proposal (proposal-id uint))
    (let ((caller tx-sender))
        (match (map-get? proposals proposal-id)
            proposal-data
            (begin
                (asserts! (or (is-eq caller (var-get contract-owner)) 
                            (is-eq caller (get proposer proposal-data))) ERR-NOT-AUTHORIZED)
                (map-set proposals proposal-id 
                    (merge proposal-data {is-active: false}))
                (ok proposal-id))
            ERR-PROPOSAL-NOT-FOUND)))

(define-public (participate-in-activity (activity-name (string-ascii 32)))
    (let ((caller tx-sender))
        (asserts! (is-member caller) ERR-MEMBER-NOT-FOUND)
        (try! (record-activity caller activity-name REPUTATION-PARTICIPATION))
        (ok REPUTATION-PARTICIPATION)))

(define-public (set-contract-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok new-owner)))

(define-public (delegate-voting-power (delegate principal))
    (let ((caller tx-sender))
        (asserts! (is-member caller) ERR-MEMBER-NOT-FOUND)
        (asserts! (is-member delegate) ERR-DELEGATE-NOT-MEMBER)
        (asserts! (not (is-eq caller delegate)) ERR-CANNOT-DELEGATE-TO-SELF)
        (let ((caller-weight (calculate-base-voting-weight caller))
              (existing-delegation (map-get? member-delegations caller)))
            (match existing-delegation
                current-delegation
                (let ((old-delegate (get delegate current-delegation)))
                    (update-delegate-power old-delegate (to-int (- caller-weight)))
                    (update-delegate-power delegate (to-int caller-weight))
                    (map-set member-delegations caller {delegate: delegate, delegated-at: stacks-block-height})
                    (ok delegate))
                (begin
                    (update-delegate-power delegate (to-int caller-weight))
                    (map-set member-delegations caller {delegate: delegate, delegated-at: stacks-block-height})
                    (ok delegate))))))

(define-public (revoke-delegation)
    (let ((caller tx-sender))
        (asserts! (is-member caller) ERR-MEMBER-NOT-FOUND)
        (match (map-get? member-delegations caller)
            delegation-data
            (let ((delegate (get delegate delegation-data))
                  (caller-weight (calculate-base-voting-weight caller)))
                (update-delegate-power delegate (to-int (- caller-weight)))
                (map-delete member-delegations caller)
                (ok delegate))
            ERR-NO-DELEGATION)))

(define-private (calculate-base-voting-weight (member principal))
    (match (map-get? dao-members member)
        member-data
        (let ((reputation (get reputation-score member-data))
              (level (get member-level member-data)))
            (+ u1 (/ reputation u50) level))
        u1))

(define-private (update-delegate-power (delegate principal) (weight-change int))
    (let ((current-power (default-to {delegator-count: u0, total-delegated-weight: u0} (map-get? delegate-power delegate)))
          (current-count (get delegator-count current-power))
          (current-weight (get total-delegated-weight current-power))
          (new-count (if (> weight-change 0) (+ current-count u1) (- current-count u1)))
          (new-weight (if (> weight-change 0)
                         (+ current-weight (to-uint weight-change))
                         (- current-weight (to-uint (- weight-change))))))
        (map-set delegate-power delegate
            {delegator-count: new-count, total-delegated-weight: new-weight})))

(define-private (apply-reputation-decay (member principal))
    (match (map-get? dao-members member)
        member-data
        (let ((current-reputation (get reputation-score member-data))
              (decay-amount (calculate-reputation-decay member))
              (new-reputation (if (> current-reputation decay-amount)
                                 (- current-reputation decay-amount)
                                 u0)))
            (if (> decay-amount u0)
                (begin
                    (map-set dao-members member
                        (merge member-data {reputation-score: new-reputation}))
                    (var-set total-reputation (- (var-get total-reputation) decay-amount))
                    (try! (update-member-level member))
                    (ok decay-amount))
                (ok u0)))
        ERR-MEMBER-NOT-FOUND))

(define-public (emergency-reset-member (member principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (is-member member) ERR-MEMBER-NOT-FOUND)
        (map-delete dao-members member)
        (var-set dao-members-count (- (var-get dao-members-count) u1))
        (ok member)))

(define-public (process-reputation-decay (member principal))
    (begin
        (asserts! (is-member member) ERR-MEMBER-NOT-FOUND)
        (try! (apply-reputation-decay member))
        (ok true)))

(define-public (set-decay-enabled (enabled bool))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set decay-enabled enabled)
        (ok enabled)))

(define-public (set-decay-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-rate u100) ERR-INVALID-DECAY-RATE)
        (var-set decay-rate new-rate)
        (ok new-rate)))

(define-public (set-decay-interval (new-interval uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (> new-interval u0) ERR-INVALID-DECAY-INTERVAL)
        (var-set decay-interval new-interval)
        (ok new-interval)))

(define-public (set-join-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set join-fee new-fee)
        (ok new-fee)))

(define-public (create-bounty (title (string-ascii 64)) (amount uint))
    (let ((caller tx-sender)
          (bounty-id (var-get next-bounty-id)))
        (asserts! (is-member caller) ERR-MEMBER-NOT-FOUND)
        (asserts! (> amount u0) ERR-INVALID-ACTIVITY)
        (match (map-get? dao-members caller)
            member-data
            (let ((current-reputation (get reputation-score member-data)))
                (asserts! (>= current-reputation amount) ERR-INSUFFICIENT-REPUTATION)
                (map-set dao-members caller
                    (merge member-data {reputation-score: (- current-reputation amount)}))
                (var-set total-reputation (- (var-get total-reputation) amount))
                (map-set bounties bounty-id
                    {
                        creator: caller,
                        title: title,
                        amount: amount,
                        claimer: none
                    })
                (var-set next-bounty-id (+ bounty-id u1))
                (ok bounty-id))
            ERR-MEMBER-NOT-FOUND)))

(define-public (claim-bounty (bounty-id uint))
    (let ((caller tx-sender))
        (asserts! (is-member caller) ERR-MEMBER-NOT-FOUND)
        (match (map-get? bounties bounty-id)
            bounty-data
            (begin
                (asserts! (is-none (get claimer bounty-data)) ERR-BOUNTY-ALREADY-CLAIMED)
                (asserts! (not (is-eq caller (get creator bounty-data))) ERR-INVALID-ACTIVITY)
                (map-set bounties bounty-id
                    (merge bounty-data {claimer: (some caller)}))
                (ok true))
            ERR-BOUNTY-NOT-FOUND)))

(define-public (approve-bounty (bounty-id uint))
    (let ((caller tx-sender))
        (match (map-get? bounties bounty-id)
            bounty-data
            (let ((creator (get creator bounty-data))
                  (amount (get amount bounty-data))
                  (claimer-opt (get claimer bounty-data)))
                (asserts! (is-eq caller creator) ERR-NOT-BOUNTY-CREATOR)
                (asserts! (is-some claimer-opt) ERR-BOUNTY-NOT-CLAIMED)
                (let ((claimer (unwrap-panic claimer-opt)))
                    (match (map-get? dao-members claimer)
                        member-data
                        (let ((current-reputation (get reputation-score member-data))
                              (new-reputation (+ current-reputation amount))
                              (activity-id (var-get next-activity-id)))
                            (map-set dao-members claimer
                                (merge member-data {reputation-score: new-reputation}))
                            (var-set total-reputation (+ (var-get total-reputation) amount))
                            (try! (update-member-level claimer))
                            (map-set member-activity-log 
                                {member: claimer, activity-id: activity-id}
                                {
                                    activity-type: "bounty-complete",
                                    reputation-earned: amount,
                                    stacks-block-height: stacks-block-height,
                                    bonus-applied: false
                                })
                            (var-set next-activity-id (+ activity-id u1))
                            (map-delete bounties bounty-id)
                            (ok amount))
                        ERR-MEMBER-NOT-FOUND)))
            ERR-BOUNTY-NOT-FOUND)))

(define-public (cancel-bounty (bounty-id uint))
    (let ((caller tx-sender))
        (match (map-get? bounties bounty-id)
            bounty-data
            (let ((creator (get creator bounty-data))
                  (amount (get amount bounty-data)))
                (asserts! (is-eq caller creator) ERR-NOT-BOUNTY-CREATOR)
                (match (map-get? dao-members creator)
                    member-data
                    (let ((current-reputation (get reputation-score member-data))
                          (new-reputation (+ current-reputation amount)))
                        (map-set dao-members creator
                            (merge member-data {reputation-score: new-reputation}))
                        (var-set total-reputation (+ (var-get total-reputation) amount))
                        (try! (update-member-level creator))
                        (map-delete bounties bounty-id)
                        (ok amount))
                    ERR-MEMBER-NOT-FOUND))
            ERR-BOUNTY-NOT-FOUND)))

(define-public (endorse-member (member principal))
    (let ((caller tx-sender))
        (asserts! (is-member caller) ERR-MEMBER-NOT-FOUND)
        (asserts! (is-member member) ERR-MEMBER-NOT-FOUND)
        (asserts! (not (is-eq caller member)) ERR-CANNOT-ENDORSE-SELF)
        (match (map-get? dao-members caller)
            caller-data
            (begin
                (asserts! (>= (get member-level caller-data) LEVEL-MEMBER) ERR-MIN-LEVEL-REQUIRED)
                (let ((last-endorsed (default-to u0 (map-get? last-endorsement caller))))
                    (asserts! (> (- stacks-block-height last-endorsed) ENDORSEMENT-COOLDOWN) ERR-ENDORSEMENT-COOLDOWN)
                    (map-set last-endorsement caller stacks-block-height)
                    (match (map-get? dao-members member)
                        member-data
                        (let ((current-reputation (get reputation-score member-data))
                              (new-reputation (+ current-reputation REPUTATION-ENDORSEMENT))
                              (activity-id (var-get next-activity-id)))
                            (map-set member-activity-log 
                                {member: member, activity-id: activity-id}
                                {
                                    activity-type: "endorsement",
                                    reputation-earned: REPUTATION-ENDORSEMENT,
                                    stacks-block-height: stacks-block-height,
                                    bonus-applied: false
                                })
                            (var-set next-activity-id (+ activity-id u1))
                            (map-set dao-members member 
                                (merge member-data {reputation-score: new-reputation}))
                            (var-set total-reputation (+ (var-get total-reputation) REPUTATION-ENDORSEMENT))
                            (try! (update-member-level member))
                            (ok true))
                        ERR-MEMBER-NOT-FOUND)))
            ERR-MEMBER-NOT-FOUND)))

(define-public (trigger-seasonal-reset)
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set last-seasonal-reset stacks-block-height)
        (var-set total-reputation u0)
        (ok stacks-block-height)))
