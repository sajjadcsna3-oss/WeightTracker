import Foundation
import Observation
import StoreKit

enum PremiumAccessState: Equatable {
  case loading, notPurchased, expired
  case active(productID: String, expirationDate: Date?)
}

@MainActor @Observable
final class PremiumService {
  static let shared = PremiumService()

  private(set) var products: [Product] = []
  private(set) var accessState: PremiumAccessState = .loading
  private(set) var purchasedProductID: String?
  private(set) var expirationDate: Date?
  private(set) var isLoading = false
  private(set) var purchaseInProgress = false
  var errorMessage: String?
  private var updatesTask: Task<Void, Never>?

  var isPremium: Bool {
    if case .active = accessState { return true }
    return false
  }
  var planTitle: String {
    switch purchasedProductID {
    case StoreKitConfiguration.yearlyProductID where !StoreKitConfiguration.yearlyProductID.isEmpty: String(localized: "Pro · Yearly")
    case StoreKitConfiguration.monthlyProductID where !StoreKitConfiguration.monthlyProductID.isEmpty: String(localized: "Pro · Monthly")
    case StoreKitConfiguration.familyYearlyProductID where !StoreKitConfiguration.familyYearlyProductID.isEmpty: String(localized: "Pro · Family")
    default: String(localized: "Weight Tracker Pro")
    }
  }
  var renewalSubtitle: String {
    if let expirationDate {
      return String(localized: "Renews \(expirationDate.formatted(.dateTime.day().month(.abbreviated).year()))")
    }
    return isPremium ? String(localized: "Subscription active") : String(localized: "View plans and premium features")
  }

  private init() { updatesTask = observeTransactionUpdates() }

  func load() async {
    guard !isLoading else { return }
    isLoading = true
    errorMessage = nil
    defer { isLoading = false }
    guard StoreKitConfiguration.isConfigured else {
      products = []
      await refreshEntitlements()
      errorMessage = "Replace the development Product IDs in StoreKitConfiguration.swift with your App Store Connect Product IDs."
      return
    }
    do {
      products = try await Product.products(for: StoreKitConfiguration.productIDs)
        .sorted { $0.price < $1.price }
      await refreshEntitlements()
      if products.isEmpty {
        errorMessage = "The App Store returned no products. Check the Product IDs and App Store Connect agreements."
      }
    } catch {
      accessState = .notPurchased
      errorMessage = error.localizedDescription
    }
  }

  func product(for plan: PremiumPlan) -> Product? {
    let id = StoreKitConfiguration.productID(for: plan)
    return products.first { $0.id == id }
  }

  @discardableResult
  func purchase(_ product: Product) async -> Bool {
    guard !purchaseInProgress else { return false }
    purchaseInProgress = true
    errorMessage = nil
    defer { purchaseInProgress = false }
    do {
      switch try await product.purchase() {
      case .success(let verification):
        let transaction = try verified(verification)
        await transaction.finish()
        await refreshEntitlements()
        return isPremium
      case .pending:
        errorMessage = "The purchase is pending approval. Premium will unlock automatically after approval."
      case .userCancelled:
        break
      @unknown default:
        errorMessage = "The App Store returned an unknown purchase result."
      }
    } catch { errorMessage = error.localizedDescription }
    return false
  }

  func restore() async {
    guard !isLoading else { return }
    isLoading = true
    errorMessage = nil
    defer { isLoading = false }
    do {
      try await AppStore.sync()
      await refreshEntitlements()
      if !isPremium { errorMessage = "No active Weight Tracker Pro subscription was found." }
    } catch { errorMessage = error.localizedDescription }
  }

  func refreshEntitlements() async {
    var best: Transaction?
    var foundExpired = false
    for await result in Transaction.currentEntitlements {
      guard let transaction = try? verified(result),
        StoreKitConfiguration.productIDs.contains(transaction.productID)
      else { continue }
      if transaction.revocationDate != nil || transaction.isUpgraded { continue }
      if let expiry = transaction.expirationDate, expiry <= .now {
        foundExpired = true
        continue
      }
      if best == nil || (transaction.expirationDate ?? .distantFuture) > (best?.expirationDate ?? .distantPast) {
        best = transaction
      }
    }
    if let transaction = best {
      purchasedProductID = transaction.productID
      expirationDate = transaction.expirationDate
      accessState = .active(productID: transaction.productID, expirationDate: transaction.expirationDate)
    } else {
      purchasedProductID = nil
      expirationDate = nil
      accessState = foundExpired ? .expired : .notPurchased
    }
  }

  private func observeTransactionUpdates() -> Task<Void, Never> {
    Task { [weak self] in
      for await result in Transaction.updates {
        guard !Task.isCancelled else { return }
        do {
          let transaction = try Self.verifyUpdate(result)
          await transaction.finish()
          await self?.refreshEntitlements()
        } catch {
          await MainActor.run { self?.errorMessage = error.localizedDescription }
        }
      }
    }
  }

  private func verified<T>(_ result: VerificationResult<T>) throws -> T {
    switch result { case .verified(let value): value; case .unverified: throw StoreKitError.notEntitled }
  }
  nonisolated private static func verifyUpdate(_ result: VerificationResult<Transaction>) throws -> Transaction {
    switch result { case .verified(let value): value; case .unverified: throw StoreKitError.notEntitled }
  }
}
