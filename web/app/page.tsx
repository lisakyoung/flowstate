'use client';

import { WalletConnect } from '@/components/WalletConnect';
import { useAccount, useReadContract, useWriteContract, useWaitForTransactionReceipt } from 'wagmi';
import { BRANCH_CONTROLLER_ABI, BRANCH_CONTROLLER_ADDRESS } from '@/lib/contracts';
import { parseEther, formatEther } from 'viem';
import { useState } from 'react';
import toast from 'react-hot-toast';

export default function Home() {
  const { isConnected } = useAccount();
  const [condition, setCondition] = useState('');
  const [probability, setProbability] = useState('5000');
  const [amount, setAmount] = useState('0.2');

  // 활성 브랜치 읽기
  const { data: activeBranches } = useReadContract({
    address: BRANCH_CONTROLLER_ADDRESS as `0x${string}`,
    abi: BRANCH_CONTROLLER_ABI,
    functionName: 'getActiveBranches',
  });

  // 브랜치 생성 쓰기
  const { writeContract, data: hash } = useWriteContract();
  
  // 트랜잭션 대기
  const { isLoading: isConfirming, isSuccess } = useWaitForTransactionReceipt({
    hash,
  });

  const handleCreateBranch = async () => {
    if (!condition) {
      toast.error('조건을 입력하세요');
      return;
    }

    try {
      const conditionHash = `0x${Buffer.from(condition).toString('hex').padEnd(64, '0')}`;
      
      await writeContract({
        address: BRANCH_CONTROLLER_ADDRESS as `0x${string}`,
        abi: BRANCH_CONTROLLER_ABI,
        functionName: 'createBranch',
        args: [conditionHash as `0x${string}`, BigInt(probability)],
        value: parseEther(amount),
      });

      toast.success('브랜치 생성 트랜잭션 전송됨!');
    } catch (error) {
      toast.error('트랜잭션 실패: ' + (error as Error).message);
    }
  };

  return (
    <main className="min-h-screen bg-gradient-to-br from-monad-primary to-monad-secondary">
      <nav className="bg-white shadow-lg">
        <div className="container mx-auto px-6 py-4 flex justify-between items-center">
          <h1 className="text-2xl font-bold text-monad-dark">FlowState</h1>
          <WalletConnect />
        </div>
      </nav>

      <div className="container mx-auto px-6 py-12">
        <div className="text-center mb-12">
          <h2 className="text-5xl font-bold text-white mb-4">
            1000개의 미래를 동시에 거래하세요
          </h2>
          <p className="text-xl text-white/80">
            Monad 기반 병렬 현실 예측 시장
          </p>
        </div>

        {isConnected ? (
          <div className="grid md:grid-cols-2 gap-8">
            {/* 브랜치 생성 폼 */}
            <div className="card">
              <h3 className="text-xl font-bold mb-4">새 브랜치 생성</h3>
              
              <div className="space-y-4">
                <div>
                  <label className="block text-sm font-medium mb-2">
                    조건 (예: ETH > 3000)
                  </label>
                  <input
                    type="text"
                    value={condition}
                    onChange={(e) => setCondition(e.target.value)}
                    className="w-full px-4 py-2 border rounded-lg"
                    placeholder="ETH 가격 > $3000"
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium mb-2">
                    초기 확률 (basis points, 10000 = 100%)
                  </label>
                  <input
                    type="number"
                    value={probability}
                    onChange={(e) => setProbability(e.target.value)}
                    className="w-full px-4 py-2 border rounded-lg"
                    min="1"
                    max="10000"
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium mb-2">
                    초기 유동성 (MON)
                  </label>
                  <input
                    type="number"
                    value={amount}
                    onChange={(e) => setAmount(e.target.value)}
                    className="w-full px-4 py-2 border rounded-lg"
                    min="0.11"
                    step="0.01"
                  />
                </div>

                <button
                  onClick={handleCreateBranch}
                  disabled={isConfirming}
                  className="w-full btn-primary disabled:opacity-50"
                >
                  {isConfirming ? '처리중...' : '브랜치 생성'}
                </button>

                {isSuccess && (
                  <div className="p-4 bg-green-100 text-green-700 rounded-lg">
                    브랜치가 성공적으로 생성되었습니다!
                  </div>
                )}
              </div>
            </div>

            {/* 활성 브랜치 목록 */}
            <div className="card">
              <h3 className="text-xl font-bold mb-4">활성 브랜치</h3>
              
              {activeBranches && activeBranches.length > 0 ? (
                <div className="space-y-2">
                  {activeBranches.map((branchId: bigint) => (
                    <div
                      key={branchId.toString()}
                      className="p-4 border rounded-lg hover:bg-gray-50"
                    >
                      <div className="flex justify-between items-center">
                        <span className="font-medium">
                          브랜치 #{branchId.toString()}
                        </span>
                        <button className="text-sm text-monad-primary hover:underline">
                          포지션 열기
                        </button>
                      </div>
                    </div>
                  ))}
                </div>
              ) : (
                <p className="text-gray-500">
                  아직 활성 브랜치가 없습니다. 첫 번째 브랜치를 생성해보세요!
                </p>
              )}
            </div>
          </div>
        ) : (
          <div className="text-center">
            <div className="card max-w-md mx-auto">
              <h3 className="text-xl font-bold mb-4">시작하기</h3>
              <p className="text-gray-600 mb-6">
                FlowState를 사용하려면 먼저 지갑을 연결하세요.
              </p>
              <WalletConnect />
            </div>
          </div>
        )}
      </div>
    </main>
  );
}