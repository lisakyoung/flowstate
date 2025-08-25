"use client";

import { useAccount, useConnect, useDisconnect } from "wagmi";
import { useState } from "react";
import toast from "react-hot-toast";

export function WalletConnect() {
  const { address, isConnected } = useAccount();
  const { connect, connectors, error, isLoading, pendingConnector } =
    useConnect();
  const { disconnect } = useDisconnect();
  const [isModalOpen, setIsModalOpen] = useState(false);

  const handleConnect = async (connector: any) => {
    try {
      await connect({ connector });
      toast.success("지갑이 연결되었습니다!");
      setIsModalOpen(false);
    } catch (err) {
      toast.error("연결 실패: " + (err as Error).message);
    }
  };

  if (isConnected && address) {
    return (
      <div className="flex items-center gap-4">
        <span className="text-sm text-gray-600">
          {address.slice(0, 6)}...{address.slice(-4)}
        </span>
        <button
          onClick={() => disconnect()}
          className="px-4 py-2 text-sm bg-red-500 text-white rounded-lg hover:bg-red-600"
        >
          연결 해제
        </button>
      </div>
    );
  }

  return (
    <>
      <button onClick={() => setIsModalOpen(true)} className="btn-primary">
        지갑 연결
      </button>

      {isModalOpen && (
        <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50">
          <div className="bg-white rounded-xl p-6 w-96">
            <h2 className="text-xl font-bold mb-4">지갑 선택</h2>

            {connectors.map((connector) => (
              <button
                key={connector.id}
                onClick={() => handleConnect(connector)}
                disabled={isLoading && pendingConnector?.id === connector.id}
                className="w-full p-4 mb-2 border rounded-lg hover:bg-gray-50 flex items-center justify-between"
              >
                <span>{connector.name}</span>
                {isLoading && pendingConnector?.id === connector.id && (
                  <span className="text-sm text-gray-500">연결중...</span>
                )}
              </button>
            ))}

            <button
              onClick={() => setIsModalOpen(false)}
              className="w-full mt-4 p-2 text-gray-600 hover:text-gray-800"
            >
              취소
            </button>
          </div>
        </div>
      )}
    </>
  );
}
