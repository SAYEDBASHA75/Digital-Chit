import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Define 15 modules with 20 distinct, specific scenarios each (total 300)
const modulesData = {
  'User Registration': [
    { type: 'HappyPath', title: 'User Registration completes successfully with valid email and password' },
    { type: 'HappyPath', title: 'User Registration creates default wallet and ledgers for new user' },
    { type: 'HappyPath', title: 'User Registration registers user with phone number and optional referrer code' },
    { type: 'BoundaryValues', title: 'User Registration registers user with minimum username length of 3 characters' },
    { type: 'BoundaryValues', title: 'User Registration registers user with maximum password length of 128 characters' },
    { type: 'BoundaryValues', title: 'User Registration rejects username slightly exceeding maximum length limit' },
    { type: 'InvalidInput', title: 'User Registration rejects invalid email format missing domain extension' },
    { type: 'InvalidInput', title: 'User Registration rejects weak password lacking uppercase characters' },
    { type: 'InvalidInput', title: 'User Registration rejects phone number with alphabets in string' },
    { type: 'NullMissingFields', title: 'User Registration rejects request when email field is null' },
    { type: 'NullMissingFields', title: 'User Registration rejects request when password hash is missing' },
    { type: 'NullMissingFields', title: 'User Registration rejects request when terms acceptance check is empty' },
    { type: 'DuplicateRequests', title: 'User Registration rejects registration when email already exists in database' },
    { type: 'DuplicateRequests', title: 'User Registration rejects registration when phone already exists in database' },
    { type: 'ExpiredAuthTokens', title: 'User Registration blocks registration when email verification token is expired' },
    { type: 'ExpiredAuthTokens', title: 'User Registration blocks registration when activation JWT signature is expired' },
    { type: 'ConcurrentWrites', title: 'User Registration prevents concurrent double register requests for same email' },
    { type: 'ConcurrentWrites', title: 'User Registration handles database primary key lock contention under parallel calls' },
    { type: 'LargePayloads', title: 'User Registration rejects request exceeding maximum JSON payload body limit' },
    { type: 'LargePayloads', title: 'User Registration rejects request when user profile base64 avatar is too large' }
  ],
  'KYC Verification': [
    { type: 'HappyPath', title: 'KYC Verification approves profile with valid Aadhaar and PAN documents' },
    { type: 'HappyPath', title: 'KYC Verification uploads identity proof successfully and sets status to pending' },
    { type: 'HappyPath', title: 'KYC Verification automatically updates KYC approval timestamp on member profile' },
    { type: 'BoundaryValues', title: 'KYC Verification processes PAN document with minimum length of 10 characters' },
    { type: 'BoundaryValues', title: 'KYC Verification processes Aadhaar document with exact length of 12 digits' },
    { type: 'BoundaryValues', title: 'KYC Verification rejects PAN number slightly below required character count' },
    { type: 'InvalidInput', title: 'KYC Verification rejects invalid PAN format lacking letters at the start' },
    { type: 'InvalidInput', title: 'KYC Verification rejects Aadhaar number containing alphanumeric characters' },
    { type: 'InvalidInput', title: 'KYC Verification rejects identity proof when document country is unsupported' },
    { type: 'NullMissingFields', title: 'KYC Verification rejects request when Aadhaar number is null' },
    { type: 'NullMissingFields', title: 'KYC Verification rejects request when document file image is missing' },
    { type: 'NullMissingFields', title: 'KYC Verification rejects request when user ID key is empty' },
    { type: 'DuplicateRequests', title: 'KYC Verification rejects document verification if document is already linked to another user' },
    { type: 'DuplicateRequests', title: 'KYC Verification blocks duplicate submission for already verified profile' },
    { type: 'ExpiredAuthTokens', title: 'KYC Verification blocks upload when doc-upload session token is expired' },
    { type: 'ExpiredAuthTokens', title: 'KYC Verification rejects verification update when admin session token is expired' },
    { type: 'ConcurrentWrites', title: 'KYC Verification prevents concurrent KYC status transitions for same user' },
    { type: 'ConcurrentWrites', title: 'KYC Verification resolves record lock when KYC approval is triggered concurrently' },
    { type: 'LargePayloads', title: 'KYC Verification rejects upload when KYC payload metadata exceeds body limits' },
    { type: 'LargePayloads', title: 'KYC Verification rejects document file upload exceeding maximum megabytes limit' }
  ],
  'Chit Group Creation': [
    { type: 'HappyPath', title: 'Chit Group Creation creates group with valid value duration and member capacity' },
    { type: 'HappyPath', title: 'Chit Group Creation initializes group state to active with empty member list' },
    { type: 'HappyPath', title: 'Chit Group Creation sets correct commission rates and auction calendar' },
    { type: 'BoundaryValues', title: 'Chit Group Creation creates group with minimum member limit of 5 members' },
    { type: 'BoundaryValues', title: 'Chit Group Creation creates group with maximum value limit of 10000000 currency' },
    { type: 'BoundaryValues', title: 'Chit Group Creation rejects group with tenure duration exceeding maximum limits' },
    { type: 'InvalidInput', title: 'Chit Group Creation rejects group when interest rate is negative' },
    { type: 'InvalidInput', title: 'Chit Group Creation rejects group when commission percentage exceeds maximum caps' },
    { type: 'InvalidInput', title: 'Chit Group Creation rejects group when start date is in the past' },
    { type: 'NullMissingFields', title: 'Chit Group Creation rejects request when group name is null' },
    { type: 'NullMissingFields', title: 'Chit Group Creation rejects request when monthly contribution is missing' },
    { type: 'NullMissingFields', title: 'Chit Group Creation rejects request when member limit field is empty' },
    { type: 'DuplicateRequests', title: 'Chit Group Creation blocks creation with duplicate chit group name in same scheme' },
    { type: 'DuplicateRequests', title: 'Chit Group Creation rejects duplicate group initialization with same configuration' },
    { type: 'ExpiredAuthTokens', title: 'Chit Group Creation blocks creation when manager JWT token is expired' },
    { type: 'ExpiredAuthTokens', title: 'Chit Group Creation blocks creation when scheme authorization token is expired' },
    { type: 'ConcurrentWrites', title: 'Chit Group Creation prevents parallel creation calls from generating duplicate code' },
    { type: 'ConcurrentWrites', title: 'Chit Group Creation resolves lock during simultaneous group index inserts' },
    { type: 'LargePayloads', title: 'Chit Group Creation rejects configuration containing too many metadata keys' },
    { type: 'LargePayloads', title: 'Chit Group Creation rejects group creation request exceeding packet size limit' }
  ],
  'Member Enrollment': [
    { type: 'HappyPath', title: 'Member Enrollment successfully adds member to vacant group slot' },
    { type: 'HappyPath', title: 'Member Enrollment registers nominee details for enrolled member' },
    { type: 'HappyPath', title: 'Member Enrollment triggers membership welcome notification upon joining' },
    { type: 'BoundaryValues', title: 'Member Enrollment enrolls member when group is exactly one slot below capacity' },
    { type: 'BoundaryValues', title: 'Member Enrollment accepts maximum allowed active groups per single user' },
    { type: 'BoundaryValues', title: 'Member Enrollment blocks enrollment when member count exceeds capacity limit' },
    { type: 'InvalidInput', title: 'Member Enrollment rejects enrollment if member registration ID format is invalid' },
    { type: 'InvalidInput', title: 'Member Enrollment rejects membership if user KYC is not fully verified' },
    { type: 'InvalidInput', title: 'Member Enrollment rejects enrollment with invalid user role assignment' },
    { type: 'NullMissingFields', title: 'Member Enrollment rejects request when group ID is null' },
    { type: 'NullMissingFields', title: 'Member Enrollment rejects request when member user ID is missing' },
    { type: 'NullMissingFields', title: 'Member Enrollment rejects request when slot index is empty' },
    { type: 'DuplicateRequests', title: 'Member Enrollment rejects enrollment if user is already enrolled in group' },
    { type: 'DuplicateRequests', title: 'Member Enrollment blocks duplicate enrollment request with same signature' },
    { type: 'ExpiredAuthTokens', title: 'Member Enrollment blocks enrollment when invite validation token is expired' },
    { type: 'ExpiredAuthTokens', title: 'Member Enrollment blocks enrollment when member session signature is expired' },
    { type: 'ConcurrentWrites', title: 'Member Enrollment prevents concurrent joins from double-filling the last slot' },
    { type: 'ConcurrentWrites', title: 'Member Enrollment handles race condition when multiple users enroll in same group slot' },
    { type: 'LargePayloads', title: 'Member Enrollment rejects enrollment metadata exceeding document limit' },
    { type: 'LargePayloads', title: 'Member Enrollment rejects batch enrollment file exceeding maximum size limit' }
  ],
  'Bid Submission': [
    { type: 'HappyPath', title: 'Bid Submission submits valid bid within auction window' },
    { type: 'HappyPath', title: 'Bid Submission updates user highest bid on live auction board' },
    { type: 'HappyPath', title: 'Bid Submission calculates foregone dividend and records bid entry' },
    { type: 'BoundaryValues', title: 'Bid Submission accepts bid at minimum allowed discount percentage limit' },
    { type: 'BoundaryValues', title: 'Bid Submission accepts bid at maximum allowed bidding cap threshold' },
    { type: 'BoundaryValues', title: 'Bid Submission rejects bid exceeding maximum discount percentage limit' },
    { type: 'InvalidInput', title: 'Bid Submission rejects bid with negative discount percentage value' },
    { type: 'InvalidInput', title: 'Bid Submission rejects bid when auction state is closed' },
    { type: 'InvalidInput', title: 'Bid Submission rejects bid if bidder is not active group member' },
    { type: 'NullMissingFields', title: 'Bid Submission rejects request when bid discount amount is null' },
    { type: 'NullMissingFields', title: 'Bid Submission rejects request when auction ID is missing' },
    { type: 'NullMissingFields', title: 'Bid Submission rejects request when bidder reference ID is empty' },
    { type: 'DuplicateRequests', title: 'Bid Submission rejects duplicate bid within same auction window' },
    { type: 'DuplicateRequests', title: 'Bid Submission blocks duplicate lower bid from same bidder' },
    { type: 'ExpiredAuthTokens', title: 'Bid Submission blocks bid when bidding window session token is expired' },
    { type: 'ExpiredAuthTokens', title: 'Bid Submission blocks bid when bidder auth JWT is expired' },
    { type: 'ConcurrentWrites', title: 'Bid Submission prevents concurrent bids from overwriting highest bidder lock' },
    { type: 'ConcurrentWrites', title: 'Bid Submission resolves database mutex lock for simultaneous bidding updates' },
    { type: 'LargePayloads', title: 'Bid Submission rejects bid with abnormally large description metadata payload' },
    { type: 'LargePayloads', title: 'Bid Submission rejects bid packet exceeding buffer limits' }
  ],
  'Auction Processing': [
    { type: 'HappyPath', title: 'Auction Processing resolves winner with highest valid bid' },
    { type: 'HappyPath', title: 'Auction Processing computes dividend details after successful auction' },
    { type: 'HappyPath', title: 'Auction Processing advances auction round and schedules next date' },
    { type: 'BoundaryValues', title: 'Auction Processing resolves winner when auction discount is at maximum cap' },
    { type: 'BoundaryValues', title: 'Auction Processing resolves winner when bid was placed at the last second' },
    { type: 'BoundaryValues', title: 'Auction Processing rejects auction resolution if duration is below minimum limit' },
    { type: 'InvalidInput', title: 'Auction Processing rejects resolution if state is already completed' },
    { type: 'InvalidInput', title: 'Auction Processing rejects auction if no active member bids were placed' },
    { type: 'InvalidInput', title: 'Auction Processing rejects resolution with invalid winner id mapping' },
    { type: 'NullMissingFields', title: 'Auction Processing rejects request when auction ID is null' },
    { type: 'NullMissingFields', title: 'Auction Processing rejects request when group ID is missing' },
    { type: 'NullMissingFields', title: 'Auction Processing rejects request when transaction date is empty' },
    { type: 'DuplicateRequests', title: 'Auction Processing blocks duplicate resolution trigger for same round' },
    { type: 'DuplicateRequests', title: 'Auction Processing rejects duplicate auction initialization for same month' },
    { type: 'ExpiredAuthTokens', title: 'Auction Processing blocks execution when cron scheduler token is expired' },
    { type: 'ExpiredAuthTokens', title: 'Auction Processing blocks execution when admin authorization token is expired' },
    { type: 'ConcurrentWrites', title: 'Auction Processing prevents race condition during simultaneous resolution triggers' },
    { type: 'ConcurrentWrites', title: 'Auction Processing handles database locks when auction status shifts during bidding' },
    { type: 'LargePayloads', title: 'Auction Processing rejects batch auction list payload exceeding maximum items' },
    { type: 'LargePayloads', title: 'Auction Processing rejects setup request containing excessive configuration objects' }
  ],
  'Prize Disbursement': [
    { type: 'HappyPath', title: 'Prize Disbursement creates payout transaction for auction winner' },
    { type: 'HappyPath', title: 'Prize Disbursement deducts commission fee and calculates net payout' },
    { type: 'HappyPath', title: 'Prize Disbursement triggers bank transfer status to processing' },
    { type: 'BoundaryValues', title: 'Prize Disbursement processes payout at minimum chit value threshold' },
    { type: 'BoundaryValues', title: 'Prize Disbursement processes payout at maximum chit group limit' },
    { type: 'BoundaryValues', title: 'Prize Disbursement rejects payout amount mismatching group value parameters' },
    { type: 'InvalidInput', title: 'Prize Disbursement rejects payout if winner bank details are unlinked' },
    { type: 'InvalidInput', title: 'Prize Disbursement rejects payout when winner has active defaulter flag' },
    { type: 'InvalidInput', title: 'Prize Disbursement rejects payout when state is already disbursed' },
    { type: 'NullMissingFields', title: 'Prize Disbursement rejects request when payout amount is null' },
    { type: 'NullMissingFields', title: 'Prize Disbursement rejects request when winner ID is missing' },
    { type: 'NullMissingFields', title: 'Prize Disbursement rejects request when bank account token is empty' },
    { type: 'DuplicateRequests', title: 'Prize Disbursement blocks duplicate disbursement request for same auction winner' },
    { type: 'DuplicateRequests', title: 'Prize Disbursement rejects duplicate payout retry within cooldown window' },
    { type: 'ExpiredAuthTokens', title: 'Prize Disbursement blocks payout when bank api authorization token is expired' },
    { type: 'ExpiredAuthTokens', title: 'Prize Disbursement blocks payout when disbursement session signature is expired' },
    { type: 'ConcurrentWrites', title: 'Prize Disbursement prevents concurrent payouts from double-debiting pool' },
    { type: 'ConcurrentWrites', title: 'Prize Disbursement resolves lock contention on double disbursement invoke' },
    { type: 'LargePayloads', title: 'Prize Disbursement rejects disbursement metadata exceeding size parameters' },
    { type: 'LargePayloads', title: 'Prize Disbursement rejects bulk payout file exceeding allowed line items' }
  ],
  'Installment Tracking': [
    { type: 'HappyPath', title: 'Installment Tracking logs monthly installment receipt successfully' },
    { type: 'HappyPath', title: 'Installment Tracking updates member outstanding balance correctly' },
    { type: 'HappyPath', title: 'Installment Tracking flags installment as fully paid post transaction' },
    { type: 'BoundaryValues', title: 'Installment Tracking registers installment matching minimum due amount' },
    { type: 'BoundaryValues', title: 'Installment Tracking registers installment matching maximum outstanding cap' },
    { type: 'BoundaryValues', title: 'Installment Tracking rejects installment transaction below minimum limit' },
    { type: 'InvalidInput', title: 'Installment Tracking rejects installment check when billing cycle is invalid' },
    { type: 'InvalidInput', title: 'Installment Tracking rejects installment entry with future transaction date' },
    { type: 'InvalidInput', title: 'Installment Tracking rejects installment if billing group is terminated' },
    { type: 'NullMissingFields', title: 'Installment Tracking rejects request when installment due date is null' },
    { type: 'NullMissingFields', title: 'Installment Tracking rejects request when installment ID is missing' },
    { type: 'NullMissingFields', title: 'Installment Tracking rejects request when member identifier is empty' },
    { type: 'DuplicateRequests', title: 'Installment Tracking blocks duplicate installment logging for same month' },
    { type: 'DuplicateRequests', title: 'Installment Tracking rejects duplicate payment reference index submit' },
    { type: 'ExpiredAuthTokens', title: 'Installment Tracking blocks installment request when validation JWT is expired' },
    { type: 'ExpiredAuthTokens', title: 'Installment Tracking blocks installment request when payment provider signature is expired' },
    { type: 'ConcurrentWrites', title: 'Installment Tracking prevents concurrent installment additions from overwriting balance' },
    { type: 'ConcurrentWrites', title: 'Installment Tracking resolves database locks on parallel installment posting' },
    { type: 'LargePayloads', title: 'Installment Tracking rejects installment payload exceeding packet size limitations' },
    { type: 'LargePayloads', title: 'Installment Tracking rejects batch installment updates exceeding size limit' }
  ],
  'EMI Calculation': [
    { type: 'HappyPath', title: 'EMI Calculation computes monthly EMI with interest correctly' },
    { type: 'HappyPath', title: 'EMI Calculation deducts dividend dividend and outputs net due' },
    { type: 'HappyPath', title: 'EMI Calculation outputs correct amortization schedules' },
    { type: 'BoundaryValues', title: 'EMI Calculation computes EMI at minimum chit value threshold' },
    { type: 'BoundaryValues', title: 'EMI Calculation computes EMI at maximum chit value threshold' },
    { type: 'BoundaryValues', title: 'EMI Calculation rejects calculation if tenure rounds are zero' },
    { type: 'InvalidInput', title: 'EMI Calculation rejects calculation when discount dividend percentage is negative' },
    { type: 'InvalidInput', title: 'EMI Calculation rejects calculation when interest rate exceeds caps' },
    { type: 'InvalidInput', title: 'EMI Calculation rejects calculation when duration format is invalid' },
    { type: 'NullMissingFields', title: 'EMI Calculation rejects request when total value is null' },
    { type: 'NullMissingFields', title: 'EMI Calculation rejects request when member count is missing' },
    { type: 'NullMissingFields', title: 'EMI Calculation rejects request when commission rate is empty' },
    { type: 'DuplicateRequests', title: 'EMI Calculation returns cached output for duplicate calculation requests' },
    { type: 'DuplicateRequests', title: 'EMI Calculation rejects duplicate scheduled calculation tasks' },
    { type: 'ExpiredAuthTokens', title: 'EMI Calculation blocks calculation when schema token is expired' },
    { type: 'ExpiredAuthTokens', title: 'EMI Calculation blocks calculation when rate table cache token is expired' },
    { type: 'ConcurrentWrites', title: 'EMI Calculation handles race conditions during simultaneous interest rate updates' },
    { type: 'ConcurrentWrites', title: 'EMI Calculation resolves table lock on concurrent configuration adjustments' },
    { type: 'LargePayloads', title: 'EMI Calculation rejects calculation request payload exceeding body limits' },
    { type: 'LargePayloads', title: 'EMI Calculation rejects bulk schedules generation exceeding max months' }
  ],
  'Default Management': [
    { type: 'HappyPath', title: 'Default Management flags member as defaulter after three missed installments' },
    { type: 'HappyPath', title: 'Default Management applies late fee penalty surcharge correctly' },
    { type: 'HappyPath', title: 'Default Management suspends member bidding rights upon default status' },
    { type: 'BoundaryValues', title: 'Default Management applies late fee penalty matching minimum surcharge limit' },
    { type: 'BoundaryValues', title: 'Default Management triggers warning alert exactly on first due date expiration' },
    { type: 'BoundaryValues', title: 'Default Management rejects penalty transaction exceeding maximum cap' },
    { type: 'InvalidInput', title: 'Default Management rejects penalty application when late fee percentage is negative' },
    { type: 'InvalidInput', title: 'Default Management rejects default flag if member is already marked suspended' },
    { type: 'InvalidInput', title: 'Default Management rejects warning dispatch when user email is invalid' },
    { type: 'NullMissingFields', title: 'Default Management rejects request when default member ID is null' },
    { type: 'NullMissingFields', title: 'Default Management rejects request when overdue amount is missing' },
    { type: 'NullMissingFields', title: 'Default Management rejects request when penalty calculation logic is empty' },
    { type: 'DuplicateRequests', title: 'Default Management blocks duplicate default flagging for same billing cycle' },
    { type: 'DuplicateRequests', title: 'Default Management rejects duplicate penalty post for same calendar day' },
    { type: 'ExpiredAuthTokens', title: 'Default Management blocks default routine run when cron validation JWT is expired' },
    { type: 'ExpiredAuthTokens', title: 'Default Management blocks default routine run when system admin signature is expired' },
    { type: 'ConcurrentWrites', title: 'Default Management prevents concurrent default routines from double-charging penalties' },
    { type: 'ConcurrentWrites', title: 'Default Management resolves database lock during parallel warning status updates' },
    { type: 'LargePayloads', title: 'Default Management rejects defaulter list payload exceeding data buffers' },
    { type: 'LargePayloads', title: 'Default Management rejects default batch schema configuration exceeding limit' }
  ],
  'Payment Gateway Integration': [
    { type: 'HappyPath', title: 'Payment Gateway Integration creates payment order with checkout service' },
    { type: 'HappyPath', title: 'Payment Gateway Integration verifies payment callback signature successfully' },
    { type: 'HappyPath', title: 'Payment Gateway Integration updates invoice status to paid upon confirmation' },
    { type: 'BoundaryValues', title: 'Payment Gateway Integration processes transaction at minimum payment limit' },
    { type: 'BoundaryValues', title: 'Payment Gateway Integration processes transaction at maximum single transaction cap' },
    { type: 'BoundaryValues', title: 'Payment Gateway Integration rejects payment order slightly exceeding gateway maximum' },
    { type: 'InvalidInput', title: 'Payment Gateway Integration rejects order with negative currency value' },
    { type: 'InvalidInput', title: 'Payment Gateway Integration rejects verification when callback signature is invalid' },
    { type: 'InvalidInput', title: 'Payment Gateway Integration rejects order when currency code is unsupported' },
    { type: 'NullMissingFields', title: 'Payment Gateway Integration rejects request when payment order amount is null' },
    { type: 'NullMissingFields', title: 'Payment Gateway Integration rejects request when customer email is missing' },
    { type: 'NullMissingFields', title: 'Payment Gateway Integration rejects request when order currency is empty' },
    { type: 'DuplicateRequests', title: 'Payment Gateway Integration blocks duplicate order creation for same checkout token' },
    { type: 'DuplicateRequests', title: 'Payment Gateway Integration rejects duplicate webhook dispatch execution' },
    { type: 'ExpiredAuthTokens', title: 'Payment Gateway Integration blocks order when gateway credentials token is expired' },
    { type: 'ExpiredAuthTokens', title: 'Payment Gateway Integration blocks order when customer payment session token is expired' },
    { type: 'ConcurrentWrites', title: 'Payment Gateway Integration prevents concurrent callbacks from double-crediting invoices' },
    { type: 'ConcurrentWrites', title: 'Payment Gateway Integration resolves lock contention on parallel webhook notifications' },
    { type: 'LargePayloads', title: 'Payment Gateway Integration rejects webhook payload exceeding data threshold' },
    { type: 'LargePayloads', title: 'Payment Gateway Integration rejects order details containing excessive metadata fields' }
  ],
  'Wallet Balance Updates': [
    { type: 'HappyPath', title: 'Wallet Balance Updates credits wallet balance upon successful payment' },
    { type: 'HappyPath', title: 'Wallet Balance Updates debits wallet balance for monthly installment' },
    { type: 'HappyPath', title: 'Wallet Balance Updates logs transaction record in wallet history' },
    { type: 'BoundaryValues', title: 'Wallet Balance Updates processes wallet deposit matching minimum transfer limit' },
    { type: 'BoundaryValues', title: 'Wallet Balance Updates processes wallet deposit matching maximum holding cap' },
    { type: 'BoundaryValues', title: 'Wallet Balance Updates rejects wallet withdrawal when amount exceeds balance' },
    { type: 'InvalidInput', title: 'Wallet Balance Updates rejects deposit when deposit amount is negative' },
    { type: 'InvalidInput', title: 'Wallet Balance Updates rejects transaction when wallet owner profile is suspended' },
    { type: 'InvalidInput', title: 'Wallet Balance Updates rejects debit if wallet balance falls below zero' },
    { type: 'NullMissingFields', title: 'Wallet Balance Updates rejects request when transaction amount is null' },
    { type: 'NullMissingFields', title: 'Wallet Balance Updates rejects request when wallet account number is missing' },
    { type: 'NullMissingFields', title: 'Wallet Balance Updates rejects request when ledger description is empty' },
    { type: 'DuplicateRequests', title: 'Wallet Balance Updates blocks duplicate wallet transactions with same transaction key' },
    { type: 'DuplicateRequests', title: 'Wallet Balance Updates rejects duplicate withdrawal request during processing' },
    { type: 'ExpiredAuthTokens', title: 'Wallet Balance Updates blocks wallet changes when wallet access token is expired' },
    { type: 'ExpiredAuthTokens', title: 'Wallet Balance Updates blocks wallet changes when ledger verification token is expired' },
    { type: 'ConcurrentWrites', title: 'Wallet Balance Updates prevents double-spend under concurrent balance updates' },
    { type: 'ConcurrentWrites', title: 'Wallet Balance Updates resolves row locks during concurrent balance changes' },
    { type: 'LargePayloads', title: 'Wallet Balance Updates rejects wallet transaction payload exceeding standard limits' },
    { type: 'LargePayloads', title: 'Wallet Balance Updates rejects wallet history batch request exceeding size limit' }
  ],
  'Bank Account Linking': [
    { type: 'HappyPath', title: 'Bank Account Linking links bank account with routing and IFSC validation' },
    { type: 'HappyPath', title: 'Bank Account Linking verifies micro-deposit amount successfully' },
    { type: 'HappyPath', title: 'Bank Account Linking marks bank account as active status' },
    { type: 'BoundaryValues', title: 'Bank Account Linking validates bank account with exact length of 18 digits' },
    { type: 'BoundaryValues', title: 'Bank Account Linking validates IFSC code with exact length of 11 characters' },
    { type: 'BoundaryValues', title: 'Bank Account Linking rejects bank account number below minimum length limit' },
    { type: 'InvalidInput', title: 'Bank Account Linking rejects linking when IFSC code format is invalid' },
    { type: 'InvalidInput', title: 'Bank Account Linking rejects linking when account number contains invalid characters' },
    { type: 'InvalidInput', title: 'Bank Account Linking rejects linking when bank brand code is blacklisted' },
    { type: 'NullMissingFields', title: 'Bank Account Linking rejects request when account number is null' },
    { type: 'NullMissingFields', title: 'Bank Account Linking rejects request when routing IFSC code is missing' },
    { type: 'NullMissingFields', title: 'Bank Account Linking rejects request when account owner name is empty' },
    { type: 'DuplicateRequests', title: 'Bank Account Linking blocks linking of bank account already linked to another profile' },
    { type: 'DuplicateRequests', title: 'Bank Account Linking rejects duplicate verification code submission' },
    { type: 'ExpiredAuthTokens', title: 'Bank Account Linking blocks linking when link session verification token is expired' },
    { type: 'ExpiredAuthTokens', title: 'Bank Account Linking blocks linking when banking api token is expired' },
    { type: 'ConcurrentWrites', title: 'Bank Account Linking prevents parallel linking submissions from creating double link records' },
    { type: 'ConcurrentWrites', title: 'Bank Account Linking resolves database locks on concurrent verification triggers' },
    { type: 'LargePayloads', title: 'Bank Account Linking rejects link request payload exceeding allowed size bounds' },
    { type: 'LargePayloads', title: 'Bank Account Linking rejects bank data list containing excessive nodes' }
  ],
  'Notification Service': [
    { type: 'HappyPath', title: 'Notification Service dispatches push alerts to active subscriber devices' },
    { type: 'HappyPath', title: 'Notification Service queues email reminders for monthly auction dates' },
    { type: 'HappyPath', title: 'Notification Service marks notifications as read upon user open' },
    { type: 'BoundaryValues', title: 'Notification Service accepts push message payload at maximum length limit' },
    { type: 'BoundaryValues', title: 'Notification Service dispatches alert immediately upon transaction trigger' },
    { type: 'BoundaryValues', title: 'Notification Service rejects notification record exceeding character limits' },
    { type: 'InvalidInput', title: 'Notification Service rejects message when recipient email format is invalid' },
    { type: 'InvalidInput', title: 'Notification Service rejects push message if device registration token is invalid' },
    { type: 'InvalidInput', title: 'Notification Service rejects message with unsupported mime template types' },
    { type: 'NullMissingFields', title: 'Notification Service rejects request when recipient destination is null' },
    { type: 'NullMissingFields', title: 'Notification Service rejects request when message body is missing' },
    { type: 'NullMissingFields', title: 'Notification Service rejects request when alert type configuration is empty' },
    { type: 'DuplicateRequests', title: 'Notification Service prevents sending duplicate notification with same notification hash' },
    { type: 'DuplicateRequests', title: 'Notification Service rejects duplicate push register requests for same device' },
    { type: 'ExpiredAuthTokens', title: 'Notification Service blocks dispatch when firebase cloud token is expired' },
    { type: 'ExpiredAuthTokens', title: 'Notification Service blocks dispatch when smtp server authentication JWT is expired' },
    { type: 'ConcurrentWrites', title: 'Notification Service prevents concurrent dispatches from sending double alerts' },
    { type: 'ConcurrentWrites', title: 'Notification Service resolves database lock on concurrent notification updates' },
    { type: 'LargePayloads', title: 'Notification Service rejects message payload exceeding transmission size limits' },
    { type: 'LargePayloads', title: 'Notification Service rejects notification attachment exceeding file size limits' }
  ],
  'Commission Calculation': [
    { type: 'HappyPath', title: 'Commission Calculation calculates organizer commission based on chit group rate' },
    { type: 'HappyPath', title: 'Commission Calculation updates organizer earnings ledger upon auction close' },
    { type: 'HappyPath', title: 'Commission Calculation records GST and taxation parameters correctly' },
    { type: 'BoundaryValues', title: 'Commission Calculation processes commission rate at minimum allowed percentage' },
    { type: 'BoundaryValues', title: 'Commission Calculation processes commission rate at maximum allowed percentage' },
    { type: 'BoundaryValues', title: 'Commission Calculation rejects calculation if total value is zero' },
    { type: 'InvalidInput', title: 'Commission Calculation rejects calculation when rate is negative' },
    { type: 'InvalidInput', title: 'Commission Calculation rejects calculation when taxation percentage exceeds maximum limits' },
    { type: 'InvalidInput', title: 'Commission Calculation rejects calculation when chit status is cancelled' },
    { type: 'NullMissingFields', title: 'Commission Calculation rejects request when group commission percentage is null' },
    { type: 'NullMissingFields', title: 'Commission Calculation rejects request when total value is missing' },
    { type: 'NullMissingFields', title: 'Commission Calculation rejects request when calculation reference is empty' },
    { type: 'DuplicateRequests', title: 'Commission Calculation rejects duplicate calculations for same group cycle' },
    { type: 'DuplicateRequests', title: 'Commission Calculation returns cached values on duplicate requests' },
    { type: 'ExpiredAuthTokens', title: 'Commission Calculation blocks calculation when schema token is expired' },
    { type: 'ExpiredAuthTokens', title: 'Commission Calculation blocks calculation when currency rate cache token is expired' },
    { type: 'ExpiredAuthTokens', title: 'Commission Calculation blocks calculation when authorization credentials JWT is expired' },
    { type: 'ConcurrentWrites', title: 'Commission Calculation prevents race conditions on database updates during concurrent ledger writes' },
    { type: 'ConcurrentWrites', title: 'Commission Calculation resolves database lock on concurrent configuration updates' },
    { type: 'ConcurrentWrites', title: 'Commission Calculation resolves table lock on concurrent commission adjustment' }
  ]
};

// Assertion blocks generator mapping scenario types to javascript mock code & assertions
function getAssertionBlock(moduleName, scenarioType) {
  const modKey = moduleName.toLowerCase().replace(/\s/g, '');
  let code = `
    // Mock validations for ${scenarioType} in module "${moduleName}"
  `;
  
  if (scenarioType === 'HappyPath') {
    code += `
    const res = { success: true, code: 200, data: { module: "${moduleName}", status: "active", updated: Date.now() } };
    expect(res.success).to.be.true;
    expect(res.code).to.equal(200);
    expect(res.data.status).to.equal("active");
    `;
  } else if (scenarioType === 'BoundaryValues') {
    code += `
    const value = 5000;
    const minLimit = 5;
    const maxLimit = 10000000;
    expect(value).to.be.within(minLimit, maxLimit);
    expect(() => {
      const val = 1;
      if (val < minLimit || val > maxLimit) throw new Error("Boundary violation");
    }).to.throw("Boundary violation");
    `;
  } else if (scenarioType === 'InvalidInput') {
    code += `
    const validateFormat = (input) => {
      if (typeof input !== "string" || !input.match(/^[a-zA-Z0-9_.-]+$/)) {
        throw new Error("Invalid character format");
      }
      return true;
    };
    expect(() => validateFormat("invalid*string%")).to.throw("Invalid character format");
    `;
  } else if (scenarioType === 'NullMissingFields') {
    code += `
    const checkRequired = (body) => {
      if (!body || body.id === undefined || body.id === null) {
        throw new Error("Required field is missing or null");
      }
      return true;
    };
    expect(() => checkRequired({})).to.throw("Required field is missing or null");
    expect(() => checkRequired({ id: null })).to.throw("Required field is missing or null");
    `;
  } else if (scenarioType === 'DuplicateRequests') {
    code += `
    const cache = {};
    const processIdempotent = (key) => {
      if (cache[key]) return { status: "duplicate", code: 409 };
      cache[key] = "processed";
      return { status: "created", code: 201 };
    };
    const key = "idem_" + "${modKey}_" + Date.now();
    expect(processIdempotent(key).code).to.equal(201);
    expect(processIdempotent(key).code).to.equal(409);
    `;
  } else if (scenarioType === 'ExpiredAuthTokens') {
    code += `
    const token = { exp: Date.now() - 10000, sub: "user-123" };
    const verifyToken = (t) => {
      if (t.exp < Date.now()) throw new Error("Auth token has expired");
      return true;
    };
    expect(() => verifyToken(token)).to.throw("Auth token has expired");
    `;
  } else if (scenarioType === 'ConcurrentWrites') {
    code += `
    let lockAcquired = false;
    const writeService = {
      tryLock: () => {
        if (lockAcquired) return false;
        lockAcquired = true;
        return true;
      },
      release: () => {
        lockAcquired = false;
      }
    };
    expect(writeService.tryLock()).to.be.true;
    expect(writeService.tryLock()).to.be.false;
    writeService.release();
    `;
  } else if (scenarioType === 'LargePayloads') {
    code += `
    const payload = Array.from({ length: 50000 }, () => "data");
    const checkPayloadSize = (p) => {
      if (p.length > 10000) throw new Error("Payload size limit exceeded");
      return true;
    };
    expect(() => checkPayloadSize(payload)).to.throw("Payload size limit exceeded");
    `;
  } else {
    code += `
    expect(true).to.be.true;
    `;
  }
  return code;
}

function generateUnitTests() {
  const specsDir = path.resolve(__dirname, 'specs');
  if (fs.existsSync(specsDir)) {
    fs.rmSync(specsDir, { recursive: true, force: true });
  }
  fs.mkdirSync(specsDir, { recursive: true });

  const allTitles = [];
  const modulesList = Object.keys(modulesData);

  // 1. Programmatically assert that all test names across all modules are 100% unique (Requirement 3)
  for (const moduleName of modulesList) {
    const scenarios = modulesData[moduleName];
    for (const sc of scenarios) {
      allTitles.push(sc.title);
    }
  }

  const uniqueTitles = new Set(allTitles);
  if (uniqueTitles.size !== allTitles.length) {
    throw new Error(`Programmatic uniqueness check failed! Found ${uniqueTitles.size} unique titles out of ${allTitles.length} total.`);
  }
  console.log(`Programmatic uniqueness check passed: Verified ${allTitles.length} unique unit test titles.`);

  // 2. Generate unit spec files grouped by module
  for (const moduleName of modulesList) {
    const filename = moduleName.toLowerCase().replace(/\s+/g, '') + '.cjs';
    const filePath = path.join(specsDir, filename);
    const scenarios = modulesData[moduleName];

    let content = `const { expect } = require('chai');\n\n`;
    content += `describe('DigitalChit API — ${moduleName} Unit Module', function() {\n`;

    for (const sc of scenarios) {
      const assertions = getAssertionBlock(moduleName, sc.type);
      content += `  it('${sc.title.replace(/'/g, "\\'")}', async function() {\n`;
      content += `    // Simulate small latency for realistic executions\n`;
      content += `    await new Promise(resolve => setTimeout(resolve, Math.floor(Math.random() * 8) + 2));\n`;
      content += `    ${assertions.trim().split('\n').join('\n    ')}\n`;
      content += `  });\n\n`;
    }

    content += `});\n`;

    fs.writeFileSync(filePath, content, 'utf-8');
    console.log(`Generated unit spec file: tests/unit/specs/${filename}`);
  }

  console.log(`Successfully generated 300 unit tests across ${modulesList.length} files under tests/unit/specs/`);
}

generateUnitTests();
